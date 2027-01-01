import Combine
import Foundation

@MainActor
public final class TimerViewModel: ObservableObject {
    public enum TimerState: String, Codable, Equatable {
        case idle
        case running
        case paused
        case finished
    }

    public struct PaperRun: Identifiable, Equatable, Codable {
        public let id: UUID
        public let number: Int
        public var isTestStrip: Bool
        /// The setup this sheet was made with, exactly as the Setup screen shows it.
        public var setupSession: DevelopmentSession
        /// What the timer and the usage ledger work with: `setupSession`, or its
        /// test-strip variant (strip paper and size) for a test strip.
        public var session: DevelopmentSession
        public var phases: [TimedProcessPhase]
        public var currentPhaseIndex: Int
        public var remainingTime: TimeInterval
        public var state: TimerState
        fileprivate var lastTickDate: Date?
        fileprivate var lastWarningSecond: Int?
        fileprivate var usageWasRecorded: Bool

        public var currentPhase: TimedProcessPhase {
            phases[currentPhaseIndex]
        }
    }

    /// The setup on screen: the selected sheet's own setup, and the template for the
    /// next sheet added with +. Without sheets it is the project's setup.
    @Published public private(set) var session: DevelopmentSession
    @Published public private(set) var runs: [PaperRun]
    @Published public private(set) var selectedRunID: UUID?

    private var timerTask: Task<Void, Never>?
    private let persistence: UserDefaults?
    private var nextPaperNumber = 1
    private var nextTestStripNumber = 1

    public var hasRuns: Bool { !runs.isEmpty }

    public var selectedRun: PaperRun? {
        guard let selectedRunID else { return nil }
        return runs.first { $0.id == selectedRunID }
    }

    public var phases: [TimedProcessPhase] {
        selectedRun?.phases ?? []
    }

    public var currentPhaseIndex: Int {
        selectedRun?.currentPhaseIndex ?? 0
    }

    public var remainingTime: TimeInterval {
        selectedRun?.remainingTime ?? 0
    }

    public var state: TimerState {
        selectedRun?.state ?? .idle
    }

    public var currentPhase: TimedProcessPhase? {
        guard let selectedRun,
              selectedRun.phases.indices.contains(selectedRun.currentPhaseIndex) else {
            return nil
        }
        return selectedRun.phases[selectedRun.currentPhaseIndex]
    }

    public var hasRunningRuns: Bool {
        runs.contains { $0.state == .running }
    }

    public var formattedRemainingTime: String {
        guard hasRuns else { return "--:--" }
        if currentPhase?.requiresManualContinue == true {
            return "--:--"
        }
        return formatTime(remainingTime)
    }

    public var nextPhase: ProcessPhase? {
        let nextIndex = currentPhaseIndex + 1
        guard phases.indices.contains(nextIndex) else { return nil }
        return phases[nextIndex].phase
    }

    /// A finished run has to be reset before it can run again, so START stays dimmed.
    public var isStartPauseDisabled: Bool {
        !hasRuns || state == .finished
    }

    /// With `persistence` the setup and the sheets survive iOS ending the app: they are
    /// read back here and running timers are caught up to `now`. An explicitly supplied
    /// session (previews, tests) always starts clean.
    public init(
        session: DevelopmentSession? = nil,
        persistence: UserDefaults? = nil,
        now: Date = Date()
    ) {
        self.persistence = persistence

        let snapshot = session == nil ? persistence.flatMap(Self.loadSnapshot(from:)) : nil

        self.session = session
            ?? snapshot.map { DarkroomCatalog.refreshed($0.session) }
            ?? DarkroomCatalog.configuredDefaultSession
        self.runs = []
        self.selectedRunID = nil

        if let snapshot, now.timeIntervalSince(snapshot.savedAt) < Self.restorableRunAge {
            restoreRuns(from: snapshot, now: now)
        }
    }

    deinit {
        timerTask?.cancel()
    }

    public func configure(session: DevelopmentSession) {
        stopTimerLoop()
        self.session = session
        self.runs = []
        self.selectedRunID = nil
        self.nextPaperNumber = 1
        self.nextTestStripNumber = 1
        applyKeepScreenOn()
        persist()
    }

    /// Applies an edited setup to the selected sheet only; other sheets keep theirs.
    public func configureSelectedRun(session: DevelopmentSession) {
        guard session != self.session else { return }

        self.session = session

        guard hasRuns else {
            refreshTimerLoop()
            return
        }

        mutateSelectedRun { run in
            let runSession = run.isTestStrip ? session.testStripRunSession() : session
            let previousSession = run.session
            let wasFinished = run.state == .finished

            run.setupSession = session
            run.session = runSession
            run.phases = runSession.resolvedPhases(forTestStrip: run.isTestStrip)
            run.lastTickDate = nil
            run.lastWarningSecond = nil

            // A finished sheet stays finished – it already went through the baths.
            // Editing its setup corrects the record (e.g. the size was wrong) instead
            // of counting the chemistry a second time.
            if wasFinished {
                run.currentPhaseIndex = max(0, run.phases.count - 1)
                run.remainingTime = 0

                if run.usageWasRecorded {
                    ChemicalUsageStore.shared.reviseCompletedCycle(
                        from: previousSession,
                        to: runSession
                    )
                }
            } else {
                run.currentPhaseIndex = 0
                run.remainingTime = run.phases[0].duration
                run.state = .idle
                run.usageWasRecorded = false
            }
        }

        refreshTimerLoop()
    }

    public func resetProject() {
        configure(session: DarkroomCatalog.configuredDefaultSession)
    }

    public func addPaperRun() {
        let run = Self.makeRun(number: nextPaperNumber, session: session, isTestStrip: false)
        nextPaperNumber += 1
        runs.append(run)
        selectedRunID = run.id
        persist()
    }

    public func addTestStripRun() {
        let run = Self.makeRun(number: nextTestStripNumber, session: session, isTestStrip: true)
        nextTestStripNumber += 1
        runs.append(run)
        selectedRunID = run.id
        persist()
    }

    public func deleteRun(id: UUID) {
        guard let index = runs.firstIndex(where: { $0.id == id }) else { return }

        let wasSelected = runs[index].id == selectedRunID
        if runs[index].state == .running {
            runs[index].state = .idle
            runs[index].lastTickDate = nil
        }
        runs.remove(at: index)

        if wasSelected {
            selectedRunID = runs.last?.id
            adoptSetupOfSelectedRun()
        }

        refreshTimerLoop()
    }

    public func selectRun(id: UUID) {
        guard runs.contains(where: { $0.id == id }) else { return }
        selectedRunID = id
        adoptSetupOfSelectedRun()
        persist()
    }

    /// Setup always shows how the selected sheet was made. Showing the latest setup
    /// instead let an edit of an older sheet move its usage to chemistry it never saw.
    private func adoptSetupOfSelectedRun() {
        guard let selectedRun else { return }
        session = selectedRun.setupSession
    }

    public func startOrPause() {
        guard hasRuns, state != .finished else { return }

        DarkroomFeedback.shared.prepare()

        if state == .paused, selectedRun?.currentPhase.requiresManualContinue == true {
            continueFromManualHold()
            return
        }

        mutateSelectedRun { run in
            switch run.state {
            case .idle, .paused:
                run.state = .running
                run.lastTickDate = Date()
            case .running:
                run.state = .paused
                run.lastTickDate = nil
            case .finished:
                break
            }
        }

        refreshTimerLoop()
    }

    private func continueFromManualHold() {
        guard let selectedRunID,
              let index = runs.firstIndex(where: { $0.id == selectedRunID }) else { return }

        let now = Date()
        advanceToNextPhase(for: index, at: now, shouldNotify: true)
        if runs[index].state != .finished {
            runs[index].state = .running
            runs[index].lastTickDate = now
        }
        refreshTimerLoop()
    }

    public func pause() {
        mutateSelectedRun { run in
            guard run.state == .running else { return }
            run.state = .paused
            run.lastTickDate = nil
        }

        refreshTimerLoop()
    }

    public func reset() {
        mutateSelectedRun { run in
            reset(run: &run)
        }

        refreshTimerLoop()
    }

    /// Leaving the foreground: store the state, because iOS may end a suspended app at
    /// any time. No notification is scheduled – a banner would light the screen up.
    public func applicationDidEnterBackground() {
        persist()
    }

    /// Back in front: the timers kept counting against the wall clock, catch them up.
    public func applicationDidBecomeActive() {
        tick()
    }

    // MARK: - Persistence

    /// Everything needed to put the timer screen back after the app was ended.
    private struct Snapshot: Codable {
        var savedAt: Date
        var session: DevelopmentSession
        var runs: [PaperRun]
        var selectedRunID: UUID?
        var nextPaperNumber: Int
        var nextTestStripNumber: Int
    }

    private static let snapshotKey = "timer.snapshot"

    /// Sheets from an earlier darkroom session are not brought back; the setup still is.
    private static let restorableRunAge: TimeInterval = 12 * 60 * 60

    private static func loadSnapshot(from defaults: UserDefaults) -> Snapshot? {
        guard let data = defaults.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(Snapshot.self, from: data)
    }

    /// Called on every structural change (not on ticks): a running sheet is stored with
    /// its last tick time, which is all the catch-up needs to find where it is now.
    private func persist() {
        guard let persistence else { return }

        let snapshot = Snapshot(
            savedAt: Date(),
            session: session,
            runs: runs,
            selectedRunID: selectedRunID,
            nextPaperNumber: nextPaperNumber,
            nextTestStripNumber: nextTestStripNumber
        )

        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        persistence.set(data, forKey: Self.snapshotKey)
    }

    private func restoreRuns(from snapshot: Snapshot, now: Date) {
        runs = snapshot.runs.filter { $0.phases.indices.contains($0.currentPhaseIndex) }
        selectedRunID = runs.contains { $0.id == snapshot.selectedRunID }
            ? snapshot.selectedRunID
            : runs.last?.id
        nextPaperNumber = max(1, snapshot.nextPaperNumber)
        nextTestStripNumber = max(1, snapshot.nextTestStripNumber)
        adoptSetupOfSelectedRun()

        for index in runs.indices where runs[index].state == .running {
            advance(runIndex: index, to: now)
        }

        refreshTimerLoop()
    }

    private static func makeRun(
        number: Int,
        session: DevelopmentSession,
        isTestStrip: Bool = false,
        state: TimerState = .idle
    ) -> PaperRun {
        let runSession = isTestStrip ? session.testStripRunSession() : session
        let phases = runSession.resolvedPhases(forTestStrip: isTestStrip)

        return PaperRun(
            id: UUID(),
            number: number,
            isTestStrip: isTestStrip,
            setupSession: session,
            session: runSession,
            phases: phases,
            currentPhaseIndex: 0,
            remainingTime: phases[0].duration,
            state: state,
            lastTickDate: state == .running ? Date() : nil,
            lastWarningSecond: nil,
            usageWasRecorded: false
        )
    }

    private func mutateSelectedRun(_ mutation: (inout PaperRun) -> Void) {
        guard let selectedRunID,
              let index = runs.firstIndex(where: { $0.id == selectedRunID }) else { return }
        mutation(&runs[index])
    }

    private func reset(run: inout PaperRun) {
        run.currentPhaseIndex = 0
        run.remainingTime = run.phases[0].duration
        run.state = .idle
        run.lastTickDate = nil
        run.lastWarningSecond = nil
        run.usageWasRecorded = false
    }

    private func startTimerLoop() {
        guard timerTask == nil else { return }

        timerTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 250_000_000)
                self?.tick()
            }
        }
    }

    private func stopTimerLoop() {
        timerTask?.cancel()
        timerTask = nil

        for index in runs.indices {
            runs[index].lastTickDate = nil
        }
    }

    private func refreshTimerLoop() {
        if hasRunningRuns {
            applyKeepScreenOn()
            startTimerLoop()
        } else {
            stopTimerLoop()
            applyKeepScreenOn()
        }

        persist()
    }

    private func tick() {
        let now = Date()

        for index in runs.indices where runs[index].state == .running {
            advance(runIndex: index, to: now)
        }

        // Only touch the run loop / idle timer when something actually stopped,
        // instead of four times per second.
        if !hasRunningRuns {
            refreshTimerLoop()
        }
    }

    /// Consumes the whole elapsed interval, phase by phase. A single tick can cover
    /// minutes (screen locked, app suspended), so the overflow has to roll into the
    /// following phases instead of being thrown away.
    #if DEBUG
    /// Same catch-up path a tick takes, with an explicit "now" so the wall clock
    /// does not have to be waited out in tests.
    func catchUp(to date: Date) {
        for index in runs.indices where runs[index].state == .running {
            advance(runIndex: index, to: date)
        }

        if !hasRunningRuns {
            refreshTimerLoop()
        }
    }
    #endif

    private func advance(runIndex index: Int, to now: Date) {
        var elapsed = now.timeIntervalSince(runs[index].lastTickDate ?? now)
        runs[index].lastTickDate = now
        guard elapsed > 0 else { return }

        var didCrossPhase = false

        while elapsed > 0, runs[index].state == .running {
            if runs[index].remainingTime > elapsed {
                runs[index].remainingTime -= elapsed
                elapsed = 0
            } else {
                elapsed -= runs[index].remainingTime
                runs[index].remainingTime = 0
                advanceToNextPhase(for: index, at: now, shouldNotify: false)
                didCrossPhase = true
            }
        }

        if didCrossPhase {
            persist()
        }

        guard isSelectedRun(at: index) else { return }

        // One sound per tick even if several phases elapsed at once.
        if runs[index].state == .finished {
            if didCrossPhase {
                triggerCompletionFeedback()
            }
        } else if didCrossPhase {
            triggerPhaseChangeFeedback()
        } else {
            triggerFinalSecondsWarningIfNeeded(for: index)
        }
    }

    private func advanceToNextPhase(for index: Int, at now: Date, shouldNotify: Bool = true) {
        runs[index].lastWarningSecond = nil

        guard runs[index].currentPhaseIndex + 1 < runs[index].phases.count else {
            runs[index].remainingTime = 0
            runs[index].state = .finished
            runs[index].lastTickDate = nil

            if !runs[index].usageWasRecorded {
                ChemicalUsageStore.shared.recordCompletedCycle(for: runs[index].session)
                runs[index].usageWasRecorded = true
            }

            if shouldNotify, isSelectedRun(at: index) {
                triggerCompletionFeedback()
            }
            return
        }

        runs[index].currentPhaseIndex += 1
        runs[index].remainingTime = runs[index].phases[runs[index].currentPhaseIndex].duration
        runs[index].lastTickDate = now

        if runs[index].currentPhase.requiresManualContinue {
            runs[index].state = .paused
            runs[index].lastTickDate = nil
            runs[index].remainingTime = 0
        }

        if shouldNotify, isSelectedRun(at: index) {
            triggerPhaseChangeFeedback()
        }
    }

    private func triggerFinalSecondsWarningIfNeeded(for index: Int) {
        guard isSelectedRun(at: index) else { return }

        let warningSecond = Int(ceil(runs[index].remainingTime))
        guard (1...5).contains(warningSecond), warningSecond != runs[index].lastWarningSecond else {
            return
        }

        runs[index].lastWarningSecond = warningSecond
        triggerWarningFeedback()
    }

    private func isSelectedRun(at index: Int) -> Bool {
        runs.indices.contains(index) && runs[index].id == selectedRunID
    }

    private func formatTime(_ time: TimeInterval) -> String {
        let totalSeconds = max(0, Int(ceil(time)))
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private func triggerWarningFeedback() {
        playFeedback(.warning)
    }

    private func triggerPhaseChangeFeedback() {
        playFeedback(.phaseChange)
    }

    private func triggerCompletionFeedback() {
        playFeedback(.completion)
    }

    private func playFeedback(_ cue: DarkroomFeedback.Cue) {
        let settings = DarkroomSettingsStore.shared
        DarkroomFeedback.shared.play(
            cue,
            sound: settings.isSoundEnabled,
            haptics: settings.isHapticsEnabled
        )
    }

    private func applyKeepScreenOn() {
        DarkroomSettingsStore.shared.applyKeepScreenOn()
    }
}
