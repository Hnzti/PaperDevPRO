import XCTest
@testable import PaperDev

@MainActor
final class TimerViewModelTests: XCTestCase {
    private func makeViewModel() -> TimerViewModel {
        TimerViewModel(session: DarkroomCatalog.defaultSession)
    }

    func testAddingRunSelectsItAndArmsFirstPhase() {
        let viewModel = makeViewModel()
        XCTAssertTrue(viewModel.isStartPauseDisabled)

        viewModel.addPaperRun()

        XCTAssertEqual(viewModel.runs.count, 1)
        XCTAssertEqual(viewModel.selectedRunID, viewModel.runs.first?.id)
        XCTAssertEqual(viewModel.currentPhaseIndex, 0)
        XCTAssertEqual(viewModel.remainingTime, viewModel.phases.first?.duration)
        XCTAssertEqual(viewModel.state, .idle)
        XCTAssertFalse(viewModel.isStartPauseDisabled)
    }

    /// A1: a tick can cover minutes (screen locked). The leftover has to roll into the
    /// following phases instead of parking the run at 0 s of the first one.
    func testCatchUpRollsOverIntoLaterPhases() throws {
        let viewModel = makeViewModel()
        viewModel.addPaperRun()

        let firstPhase = try XCTUnwrap(viewModel.phases.first)
        let secondPhase = viewModel.phases[1]
        let start = Date()
        viewModel.startOrPause()

        viewModel.catchUp(to: start.addingTimeInterval(firstPhase.duration + 2))

        XCTAssertEqual(viewModel.currentPhaseIndex, 1)
        XCTAssertEqual(viewModel.remainingTime, secondPhase.duration - 2, accuracy: 0.5)
        XCTAssertEqual(viewModel.state, .running)
    }

    func testCatchUpBeyondTheLastPhaseFinishesTheRunAndDisablesStart() {
        let viewModel = makeViewModel()
        viewModel.addPaperRun()

        let total = viewModel.phases.reduce(0) { $0 + $1.duration }
        let start = Date()
        viewModel.startOrPause()

        viewModel.catchUp(to: start.addingTimeInterval(total + 60))

        XCTAssertEqual(viewModel.state, .finished)
        XCTAssertEqual(viewModel.remainingTime, 0)
        XCTAssertEqual(viewModel.currentPhaseIndex, viewModel.phases.count - 1)
        // B12: a finished run must be reset before it can run again.
        XCTAssertTrue(viewModel.isStartPauseDisabled)

        viewModel.startOrPause()
        XCTAssertEqual(viewModel.state, .finished)

        viewModel.reset()
        XCTAssertEqual(viewModel.state, .idle)
        XCTAssertEqual(viewModel.currentPhaseIndex, 0)
        XCTAssertFalse(viewModel.isStartPauseDisabled)
    }

    func testPausedRunDoesNotConsumeTime() throws {
        let viewModel = makeViewModel()
        viewModel.addPaperRun()

        let start = Date()
        viewModel.startOrPause()
        viewModel.catchUp(to: start.addingTimeInterval(5))
        viewModel.pause()

        let remainingWhenPaused = viewModel.remainingTime
        viewModel.catchUp(to: start.addingTimeInterval(500))

        XCTAssertEqual(viewModel.state, .paused)
        XCTAssertEqual(viewModel.remainingTime, remainingWhenPaused)
    }

    /// A2: several sheets run at the same time; only the selected one makes noise,
    /// but every running sheet has to keep counting down.
    func testParallelRunsAllAdvance() {
        let viewModel = makeViewModel()
        viewModel.addPaperRun()
        let first = viewModel.runs[0].id
        viewModel.startOrPause()

        viewModel.addTestStripRun()
        let second = viewModel.runs[1].id
        viewModel.startOrPause()

        let start = Date()
        viewModel.catchUp(to: start.addingTimeInterval(5))

        for run in viewModel.runs {
            XCTAssertEqual(run.state, .running, "\(run.number)")
            XCTAssertLessThan(run.remainingTime, run.phases[0].duration, "\(run.number)")
        }

        viewModel.selectRun(id: first)
        XCTAssertEqual(viewModel.selectedRunID, first)
        viewModel.deleteRun(id: first)
        XCTAssertEqual(viewModel.selectedRunID, second)
    }

    func testTestStripRunUsesTestStripPaperAndSize() throws {
        var session = DarkroomCatalog.defaultSession
        let stripPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-fb-classic"))
        session.testStripPaper = stripPaper
        session.testStripPaperSize = PaperSize(widthCentimeters: 2.5, heightCentimeters: 10)

        let viewModel = TimerViewModel(session: session)
        viewModel.addTestStripRun()

        let run = try XCTUnwrap(viewModel.runs.first)
        XCTAssertTrue(run.isTestStrip)
        XCTAssertEqual(run.session.paper.id, stripPaper.id)
        XCTAssertEqual(run.session.paperSize.widthCentimeters, 2.5)
        XCTAssertFalse(run.phases.contains { $0.phase == .transferToWash })
        XCTAssertFalse(run.phases.contains { $0.phase == .wash })
        XCTAssertEqual(run.phases.last?.phase, .fixer)
    }

    func testTestStripRunKeepsWashWhenEnabled() throws {
        var session = DarkroomCatalog.defaultSession
        session.isTestStripWashEnabled = true

        let viewModel = TimerViewModel(session: session)
        viewModel.addTestStripRun()

        let run = try XCTUnwrap(viewModel.runs.first)
        XCTAssertTrue(run.phases.contains { $0.phase == .transferToWash })
        XCTAssertTrue(run.phases.contains { $0.phase == .wash })
    }

    func testPaperRunKeepsWashWhenTestStripWashIsOff() throws {
        var session = DarkroomCatalog.defaultSession
        session.isTestStripWashEnabled = false

        let viewModel = TimerViewModel(session: session)
        viewModel.addPaperRun()

        let run = try XCTUnwrap(viewModel.runs.first)
        XCTAssertTrue(run.phases.contains { $0.phase == .transferToWash })
        XCTAssertTrue(run.phases.contains { $0.phase == .wash })
    }

    /// B13: resetting the project goes back to the catalog defaults and drops the sheets.
    func testResetProjectRestoresDefaultsAndClearsRuns() {
        let viewModel = makeViewModel()
        viewModel.addPaperRun()
        viewModel.startOrPause()

        viewModel.resetProject()

        XCTAssertTrue(viewModel.runs.isEmpty)
        XCTAssertNil(viewModel.selectedRunID)
        XCTAssertEqual(viewModel.session.paper.id, DarkroomCatalog.defaultSession.paper.id)
        XCTAssertTrue(viewModel.isStartPauseDisabled)
    }

    /// B14/B15: changing the setup re-derives the phases of the selected sheet at once.
    func testConfiguringSelectedRunAppliesNewTimesImmediately() throws {
        let viewModel = makeViewModel()
        viewModel.addPaperRun()
        viewModel.startOrPause()

        var session = viewModel.session
        session.phaseDurationOverrides[.developer] = 42

        viewModel.configureSelectedRun(session: session)

        XCTAssertEqual(viewModel.phases.first?.duration, 42)
        XCTAssertEqual(viewModel.remainingTime, 42)
        XCTAssertEqual(viewModel.state, .idle)
    }

    /// 12: a finished sheet can be corrected (wrong size) without paying for the
    /// chemistry twice, and it must not become runnable again.
    func testEditingFinishedRunRevisesUsageInsteadOfCountingItAgain() throws {
        let store = ChemicalUsageStore.shared
        var session = DarkroomCatalog.defaultSession
        let smallSize = try XCTUnwrap(session.paper.availableSizes.first)
        let largeSize = try XCTUnwrap(session.paper.availableSizes.last)
        session.paperSize = smallSize
        store.reset(chemical: session.developer, dilution: session.developerDilution)

        let viewModel = TimerViewModel(session: session)
        viewModel.addPaperRun()
        let start = Date()
        viewModel.startOrPause()
        viewModel.catchUp(to: start.addingTimeInterval(viewModel.phases.reduce(0) { $0 + $1.duration } + 60))
        XCTAssertEqual(viewModel.state, .finished)

        let recorded = store.entries(for: session.developer, dilution: session.developerDilution)
        XCTAssertEqual(recorded.count, 1)
        XCTAssertEqual(recorded.first?.areaSquareMeters, smallSize.areaSquareMeters)

        session.paperSize = largeSize
        viewModel.configureSelectedRun(session: session)

        let revised = store.entries(for: session.developer, dilution: session.developerDilution)
        XCTAssertEqual(revised.count, 1)
        XCTAssertEqual(revised.first?.areaSquareMeters, largeSize.areaSquareMeters)
        XCTAssertEqual(viewModel.state, .finished)
        XCTAssertTrue(viewModel.isStartPauseDisabled)
        XCTAssertEqual(viewModel.session.paperSize.id, largeSize.id)

        store.reset(chemical: session.developer, dilution: session.developerDilution)
    }

    /// The final rinse is counted like any other bath, but only when it really ran:
    /// with a stabiliser in use the wetting agent is left out of the process.
    func testWettingAgentIsCountedOnlyWhenItTakesPart() throws {
        let store = ChemicalUsageStore.shared
        let wettingAgent = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-ilfotol"))
        let wettingDilution = try XCTUnwrap(wettingAgent.dilutions.first)
        let stabilizer = try XCTUnwrap(DarkroomCatalog.chemical(id: "adox-adostab"))
        let stabilizerDilution = try XCTUnwrap(stabilizer.dilutions.first)
        store.reset(chemical: wettingAgent, dilution: wettingDilution)
        store.reset(chemical: stabilizer, dilution: stabilizerDilution)
        defer {
            store.reset(chemical: wettingAgent, dilution: wettingDilution)
            store.reset(chemical: stabilizer, dilution: stabilizerDilution)
        }

        var session = DarkroomCatalog.defaultSession
        session.isWettingAgentEnabled = true
        session.wettingAgent = wettingAgent
        session.wettingAgentDilution = wettingDilution

        func runToTheEnd(_ session: DevelopmentSession) {
            let viewModel = TimerViewModel(session: session)
            viewModel.addPaperRun()
            let start = Date()
            viewModel.startOrPause()
            viewModel.catchUp(to: start.addingTimeInterval(viewModel.phases.reduce(0) { $0 + $1.duration } + 60))

            // The rinse has no printed time: the run holds there until it is tapped,
            // and only then is the sheet finished and the bath counted.
            if viewModel.currentPhase?.requiresManualContinue == true {
                XCTAssertEqual(viewModel.currentPhase?.phase, .wettingAgent)
                XCTAssertEqual(viewModel.state, .paused)
                XCTAssertEqual(viewModel.formattedRemainingTime, "--:--")
                XCTAssertEqual(store.count(for: wettingAgent, dilution: wettingDilution), 0)
                viewModel.startOrPause()
            }
            XCTAssertEqual(viewModel.state, .finished)
            XCTAssertEqual(viewModel.phases.last?.phase, session.resolvedPhases().last?.phase)
        }

        runToTheEnd(session)
        XCTAssertEqual(store.count(for: wettingAgent, dilution: wettingDilution), 1)

        session.isStabilizingEnabled = true
        session.stabilizer = stabilizer
        session.stabilizerDilution = stabilizerDilution
        runToTheEnd(session)
        XCTAssertEqual(store.count(for: wettingAgent, dilution: wettingDilution), 1)
        XCTAssertEqual(store.count(for: stabilizer, dilution: stabilizerDilution), 1)
    }

    func testFormattedRemainingTimeShowsPlaceholderWithoutRuns() {
        let viewModel = makeViewModel()
        XCTAssertEqual(viewModel.formattedRemainingTime, "--:--")

        viewModel.addPaperRun()
        XCTAssertNotEqual(viewModel.formattedRemainingTime, "--:--")
    }

    func testVisualToningPausesUntilResumeThenContinuesToWash() throws {
        var session = DarkroomCatalog.defaultSession
        let toner = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-harman-selenium"))
        session.isToningEnabled = true
        session.toner = toner
        session.tonerDilution = try XCTUnwrap(toner.dilutions.first { $0.ratio == "1+3" })
        session.isToningManualContinue = true

        let viewModel = TimerViewModel(session: session)
        viewModel.addPaperRun()

        let timeUntilToning = viewModel.phases
            .prefix { $0.phase != .toning }
            .reduce(0) { $0 + $1.duration }
        let start = Date()
        viewModel.startOrPause()
        viewModel.catchUp(to: start.addingTimeInterval(timeUntilToning + 1))

        XCTAssertEqual(viewModel.currentPhase?.phase, .toning)
        XCTAssertTrue(viewModel.currentPhase?.requiresManualContinue == true)
        XCTAssertEqual(viewModel.state, .paused)
        XCTAssertEqual(viewModel.formattedRemainingTime, "--:--")

        viewModel.startOrPause()

        XCTAssertEqual(viewModel.currentPhase?.phase, .transferToWashAfterToning)
        XCTAssertEqual(viewModel.state, .running)
    }

    // MARK: - Setup belongs to the sheet

    func testSelectingASheetShowsTheSetupItWasMadeWith() throws {
        let first = DarkroomCatalog.defaultSession
        var second = first
        second.developerVolumeMilliliters = 2_500

        let viewModel = TimerViewModel(session: first)
        viewModel.addPaperRun()
        viewModel.addPaperRun()
        viewModel.configureSelectedRun(session: second)
        let sheets = viewModel.runs

        XCTAssertEqual(viewModel.session, second)
        XCTAssertEqual(sheets[0].setupSession, first)
        XCTAssertEqual(sheets[1].setupSession, second)

        viewModel.selectRun(id: sheets[0].id)
        XCTAssertEqual(viewModel.session, first)

        // + continues with what Setup shows for the selected sheet.
        viewModel.addPaperRun()
        XCTAssertEqual(viewModel.runs.last?.setupSession, first)

        viewModel.selectRun(id: sheets[1].id)
        XCTAssertEqual(viewModel.session, second)

        viewModel.deleteRun(id: sheets[1].id)
        XCTAssertEqual(viewModel.session, viewModel.selectedRun?.setupSession)
    }

    func testSelectingATestStripShowsTheFullSetupNotTheStripVariant() throws {
        var session = DarkroomCatalog.defaultSession
        session.testStripPaperSize = PaperSize(widthCentimeters: 2.5, heightCentimeters: 10)
        var other = session
        other.fixerVolumeMilliliters = 750

        let viewModel = TimerViewModel(session: session)
        viewModel.addTestStripRun()
        viewModel.addPaperRun()
        viewModel.configureSelectedRun(session: other)

        let strip = try XCTUnwrap(viewModel.runs.first)
        viewModel.selectRun(id: strip.id)

        XCTAssertEqual(viewModel.session, session)
        XCTAssertEqual(viewModel.session.paperSize.id, session.paperSize.id)
        XCTAssertEqual(strip.session.paperSize.widthCentimeters, 2.5)
    }

    /// An older finished sheet used to be rewritten with the latest setup, which moved
    /// its usage to a developer it never went through.
    func testEditingAnOlderFinishedSheetKeepsItsOwnChemistry() throws {
        let store = ChemicalUsageStore.shared
        var original = DarkroomCatalog.defaultSession
        let smallSize = try XCTUnwrap(original.paper.availableSizes.first)
        let largeSize = try XCTUnwrap(original.paper.availableSizes.last)
        original.paperSize = smallSize

        let otherDeveloper = try XCTUnwrap(
            DarkroomCatalog.developers.first { $0.id != original.developer.id }
        )
        var later = original
        later.developer = otherDeveloper
        later.developerDilution = otherDeveloper.preferredDilution(for: original.paper)

        func resetBoth() {
            store.reset(chemical: original.developer, dilution: original.developerDilution)
            store.reset(chemical: later.developer, dilution: later.developerDilution)
        }
        resetBoth()
        defer { resetBoth() }

        let viewModel = TimerViewModel(session: original)
        viewModel.addPaperRun()
        let finishedID = try XCTUnwrap(viewModel.selectedRunID)
        let start = Date()
        viewModel.startOrPause()
        viewModel.catchUp(to: start.addingTimeInterval(viewModel.phases.reduce(0) { $0 + $1.duration } + 60))
        XCTAssertEqual(viewModel.state, .finished)

        viewModel.addPaperRun()
        viewModel.configureSelectedRun(session: later)

        viewModel.selectRun(id: finishedID)
        var corrected = viewModel.session
        XCTAssertEqual(corrected.developer.id, original.developer.id)
        corrected.paperSize = largeSize
        viewModel.configureSelectedRun(session: corrected)

        let originalUsage = store.entries(for: original.developer, dilution: original.developerDilution)
        XCTAssertEqual(originalUsage.count, 1)
        XCTAssertEqual(originalUsage.first?.areaSquareMeters, largeSize.areaSquareMeters)
        XCTAssertEqual(store.count(for: later.developer, dilution: later.developerDilution), 0)
    }

    // MARK: - Surviving a relaunch

    private func withIsolatedDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "TimerViewModelTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    /// iOS may end a suspended app; a running sheet has to come back where the wall
    /// clock says it is, not where it was when the app left the screen.
    func testRunningSheetIsRestoredAndCaughtUpAfterRelaunch() throws {
        try withIsolatedDefaults { defaults in
            let first = TimerViewModel(persistence: defaults)
            first.addPaperRun()
            let firstPhase = try XCTUnwrap(first.phases.first)
            let secondPhase = first.phases[1]
            let start = Date()
            first.startOrPause()
            first.applicationDidEnterBackground()

            let relaunched = TimerViewModel(
                persistence: defaults,
                now: start.addingTimeInterval(firstPhase.duration + 2)
            )

            XCTAssertEqual(relaunched.runs.map(\.id), first.runs.map(\.id))
            XCTAssertEqual(relaunched.selectedRunID, first.selectedRunID)
            XCTAssertEqual(relaunched.currentPhaseIndex, 1)
            XCTAssertEqual(relaunched.remainingTime, secondPhase.duration - 2, accuracy: 0.5)
            XCTAssertEqual(relaunched.state, .running)
        }
    }

    func testPausedSheetSetupAndNumberingSurviveRelaunch() throws {
        try withIsolatedDefaults { defaults in
            let first = TimerViewModel(persistence: defaults)
            var session = first.session
            session.developerVolumeMilliliters = 2_500
            first.configureSelectedRun(session: session)

            first.addPaperRun()
            first.addTestStripRun()
            first.selectRun(id: first.runs[0].id)
            first.startOrPause()
            first.pause()
            let remaining = first.remainingTime

            let relaunched = TimerViewModel(
                persistence: defaults,
                now: Date().addingTimeInterval(60 * 60)
            )

            XCTAssertEqual(relaunched.session, session)
            XCTAssertEqual(relaunched.runs.map(\.id), first.runs.map(\.id))
            XCTAssertEqual(relaunched.runs.map(\.isTestStrip), [false, true])
            XCTAssertEqual(relaunched.selectedRunID, first.runs[0].id)
            XCTAssertEqual(relaunched.state, .paused)
            XCTAssertEqual(relaunched.remainingTime, remaining, accuracy: 0.001)

            relaunched.addPaperRun()
            XCTAssertEqual(relaunched.runs.last?.number, 2)
        }
    }

    func testSheetFinishedWhileTheAppWasGoneIsCountedExactlyOnce() throws {
        try withIsolatedDefaults { defaults in
            let store = ChemicalUsageStore.shared
            let first = TimerViewModel(persistence: defaults)
            let session = first.session
            store.reset(chemical: session.developer, dilution: session.developerDilution)
            defer { store.reset(chemical: session.developer, dilution: session.developerDilution) }

            first.addPaperRun()
            let total = first.phases.reduce(0) { $0 + $1.duration }
            let start = Date()
            first.startOrPause()
            first.applicationDidEnterBackground()

            let relaunched = TimerViewModel(
                persistence: defaults,
                now: start.addingTimeInterval(total + 60)
            )
            XCTAssertEqual(relaunched.state, .finished)
            XCTAssertTrue(relaunched.isStartPauseDisabled)
            XCTAssertEqual(store.count(for: session.developer, dilution: session.developerDilution), 1)

            let relaunchedAgain = TimerViewModel(
                persistence: defaults,
                now: start.addingTimeInterval(total + 120)
            )
            XCTAssertEqual(relaunchedAgain.state, .finished)
            XCTAssertEqual(store.count(for: session.developer, dilution: session.developerDilution), 1)
        }
    }

    func testSheetsFromAnEarlierSessionAreDroppedButTheSetupIsKept() throws {
        try withIsolatedDefaults { defaults in
            let first = TimerViewModel(persistence: defaults)
            var session = first.session
            session.fixerVolumeMilliliters = 750
            first.configureSelectedRun(session: session)
            first.addPaperRun()
            first.startOrPause()
            first.applicationDidEnterBackground()

            let nextDay = TimerViewModel(
                persistence: defaults,
                now: Date().addingTimeInterval(13 * 60 * 60)
            )

            XCTAssertFalse(nextDay.hasRuns)
            XCTAssertNil(nextDay.selectedRunID)
            XCTAssertEqual(nextDay.session, session)

            nextDay.addPaperRun()
            XCTAssertEqual(nextDay.runs.last?.number, 1)
        }
    }

    func testExplicitSessionAndMissingPersistenceStartClean() throws {
        try withIsolatedDefaults { defaults in
            let first = TimerViewModel(persistence: defaults)
            first.addPaperRun()

            XCTAssertFalse(TimerViewModel(session: DarkroomCatalog.defaultSession, persistence: defaults).hasRuns)
            XCTAssertFalse(TimerViewModel().hasRuns)
        }
    }

    func testResetProjectClearsTheStoredSheets() throws {
        try withIsolatedDefaults { defaults in
            let first = TimerViewModel(persistence: defaults)
            first.addPaperRun()
            first.resetProject()

            XCTAssertFalse(TimerViewModel(persistence: defaults).hasRuns)
        }
    }
}
