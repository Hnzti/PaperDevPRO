import XCTest
@testable import PaperDev

/// Walks the whole catalog instead of spot-checking single products: every paper with
/// every chemical, dilution and optional bath has to give a process the timer can run.
///
/// `DarkroomCatalogTests` checks single values against their datasheets; these tests
/// check that nothing in the catalog – today's or a future addition – produces a zero
/// time, a step out of order or a bath that is not offered for any paper.
final class CatalogSweepTests: XCTestCase {
    private var papers: [Paper] { DarkroomCatalog.papers }

    /// Collects what is wrong instead of failing on the first item, and reports a
    /// readable sample: a sweep that trips on one rule would otherwise print thousands
    /// of failures.
    private func assertNoProblems(
        _ problems: [String],
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard !problems.isEmpty else { return }
        let sample = problems.prefix(12).joined(separator: "\n")
        XCTFail("\(problems.count) problem(s), first ones:\n\(sample)", file: file, line: line)
    }

    private func session(
        paper: Paper,
        developer: Chemical,
        developerDilution: ChemicalDilution? = nil,
        stopBath: Chemical,
        stopBathDilution: ChemicalDilution? = nil,
        fixer: Chemical,
        fixerDilution: ChemicalDilution? = nil
    ) -> DevelopmentSession {
        DevelopmentSession(
            paper: paper,
            paperSize: paper.availableSizes[0],
            developer: developer,
            developerDilution: developerDilution ?? developer.preferredDilution(for: paper),
            stopBath: stopBath,
            stopBathDilution: stopBathDilution ?? stopBath.preferredDilution(for: paper),
            fixer: fixer,
            fixerDilution: fixerDilution ?? fixer.preferredDilution(for: paper),
            developerTemperatureCelsius: 20,
            stopBathTemperatureCelsius: 20,
            fixerTemperatureCelsius: 20
        )
    }

    /// The setup the app itself would pick for a paper: the first chemistry offered.
    private func baseSession(for paper: Paper) throws -> DevelopmentSession {
        session(
            paper: paper,
            developer: try XCTUnwrap(DarkroomCatalog.developers.first { $0.isApplicable(for: paper) }, paper.id),
            stopBath: try XCTUnwrap(DarkroomCatalog.stopBaths.first { $0.isApplicable(for: paper) }, paper.id),
            fixer: try XCTUnwrap(DarkroomCatalog.fixers.first { $0.isApplicable(for: paper) }, paper.id)
        )
    }

    /// What has to hold for any list of steps the timer is given.
    private func problems(in phases: [TimedProcessPhase], _ context: String) -> [String] {
        var problems: [String] = []
        let order = ProcessPhase.allCases

        guard let first = phases.first, let last = phases.last else {
            return ["\(context): no phases"]
        }

        if first.phase != .developer {
            problems.append("\(context): starts with \(first.phase.rawValue)")
        }
        if last.phase.isTransfer {
            problems.append("\(context): ends with the transfer \(last.phase.rawValue)")
        }

        var previousIndex = -1
        for (position, timed) in phases.enumerated() {
            let name = timed.phase.rawValue
            let index = order.firstIndex(of: timed.phase) ?? -1

            // Strictly rising also means no step appears twice: the timer identifies
            // a step by its phase.
            if index <= previousIndex {
                problems.append("\(context): \(name) is out of order or repeated")
            }
            previousIndex = index

            // Bath, transfer, bath, transfer …
            if timed.phase.isTransfer != (position % 2 == 1) {
                problems.append("\(context): \(name) at position \(position) breaks bath/transfer alternation")
            }

            if !timed.duration.isFinite || timed.duration < 0 {
                problems.append("\(context): \(name) has duration \(timed.duration)")
            }

            if timed.requiresManualContinue {
                if timed.phase != .toning && timed.phase != .wettingAgent {
                    problems.append("\(context): \(name) waits for a tap")
                }
                if timed.duration != 0 {
                    problems.append("\(context): \(name) waits for a tap but has a duration")
                }
            } else if timed.duration <= 0 {
                problems.append("\(context): \(name) would be over at once (\(timed.duration) s)")
            }
        }

        return problems
    }

    private func contains(_ phase: ProcessPhase, in phases: [TimedProcessPhase]) -> Bool {
        phases.contains { $0.phase == phase }
    }

    // MARK: - Every paper can be processed

    func testEveryPaperIsOfferedEveryRequiredBath() {
        var problems: [String] = []

        for paper in papers {
            let offers: [(String, [Chemical])] = [
                ("developer", DarkroomCatalog.developers),
                ("stop bath", DarkroomCatalog.stopBaths),
                ("fixer", DarkroomCatalog.fixers)
            ]
            for (role, chemicals) in offers where !chemicals.contains(where: { $0.isApplicable(for: paper) }) {
                problems.append("\(paper.id): no \(role) is offered")
            }

            // The setup screen picks the developer with the datasheet seal for a paper.
            if !DarkroomCatalog.developers.contains(where: { $0.isDocumented(for: paper) }) {
                problems.append("\(paper.id): no developer carries the datasheet seal")
            }
        }

        assertNoProblems(problems)
    }

    /// Whatever is offered for a paper must come with a dilution that is offered too,
    /// otherwise the chemistry picker would lead to an empty dilution picker.
    /// The developer list shows a seal or a warning triangle next to each developer.
    /// A developer of another brand than the paper may be offered, but only with the
    /// triangle; one whose datasheet lists single papers is offered for those alone.
    func testDevelopersOfAnotherBrandAreOfferedOnlyWithoutTheSeal() {
        var problems: [String] = []

        for developer in DarkroomCatalog.developers {
            let rules = developer.dilutions.flatMap(\.timeRules)
            let listedPaperIDs = Set(rules.compactMap(\.paperID))
            let hasGeneralTime = rules.contains { $0.paperID == nil }

            for paper in papers {
                let sameBrand = DarkroomBrandFamily.sharesDocumentation(
                    developer.manufacturer,
                    paper.manufacturer
                )
                let isListed = listedPaperIDs.contains(paper.id)

                if !sameBrand, !isListed, developer.isDocumented(for: paper) {
                    problems.append("\(developer.id) carries the seal on \(paper.id)")
                }
                if !hasGeneralTime, developer.isApplicable(for: paper) != isListed {
                    problems.append("\(developer.id) is offered wrongly for \(paper.id)")
                }
            }
        }

        assertNoProblems(problems)
    }

    func testEveryOfferedChemicalHasAnOfferedDilution() {
        var problems: [String] = []

        for paper in papers {
            for chemical in DarkroomCatalog.chemicals where chemical.isApplicable(for: paper) {
                let preferred = chemical.preferredDilution(for: paper)
                if !chemical.dilutions.contains(preferred) {
                    problems.append("\(paper.id) + \(chemical.id): preferred dilution is not one of its own")
                }

                // A toner may be offered for its capacity alone, a wetting agent has
                // no printed time at all; the three required baths need a real time.
                guard ChemicalRole.required.contains(chemical.role) else { continue }
                if !chemical.dilutions.contains(where: { $0.isApplicable(for: paper, chemical: chemical) }) {
                    problems.append("\(paper.id) + \(chemical.id): offered without any usable dilution")
                }
                if !preferred.isApplicable(for: paper, chemical: chemical) {
                    problems.append("\(paper.id) + \(chemical.id): preferred dilution \(preferred.ratio) is not usable")
                }
            }
        }

        assertNoProblems(problems)
    }

    func testEveryPaperDeveloperStopBathAndFixerCombinationGivesARunnableProcess() {
        var problems: [String] = []
        var combinations = 0

        for paper in papers {
            let developers = DarkroomCatalog.developers.filter { $0.isApplicable(for: paper) }
            let stopBaths = DarkroomCatalog.stopBaths.filter { $0.isApplicable(for: paper) }
            let fixers = DarkroomCatalog.fixers.filter { $0.isApplicable(for: paper) }

            for developer in developers {
                let dilutions = developer.dilutions.filter { $0.isApplicable(for: paper, chemical: developer) }
                for dilution in dilutions {
                    for stopBath in stopBaths {
                        for fixer in fixers {
                            combinations += 1
                            let session = session(
                                paper: paper,
                                developer: developer,
                                developerDilution: dilution,
                                stopBath: stopBath,
                                fixer: fixer
                            )
                            let context = "\(paper.id) + \(developer.id) \(dilution.ratio) + \(stopBath.id) + \(fixer.id)"

                            let phases = session.resolvedPhases()
                            problems += self.problems(in: phases, context)
                            if phases.last?.phase != .wash {
                                problems.append("\(context): does not end with the wash")
                            }

                            let strip = session.testStripRunSession().resolvedPhases(forTestStrip: true)
                            problems += self.problems(in: strip, "\(context) [strip]")
                            if strip.last?.phase != .fixer {
                                problems.append("\(context): test strip does not end with the fixer")
                            }
                        }
                    }
                }
            }
        }

        XCTAssertGreaterThan(combinations, 1_000, "The sweep should cover the catalog, not a handful of items")
        assertNoProblems(problems)
    }

    /// The combination sweep above uses each stop bath and fixer at the dilution the
    /// app picks; this one goes through all their dilutions.
    func testEveryStopBathAndFixerDilutionGivesARunnableProcess() throws {
        var problems: [String] = []

        for paper in papers {
            let base = try baseSession(for: paper)

            for stopBath in DarkroomCatalog.stopBaths where stopBath.isApplicable(for: paper) {
                for dilution in stopBath.dilutions where dilution.isApplicable(for: paper, chemical: stopBath) {
                    var session = base
                    session.stopBath = stopBath
                    session.stopBathDilution = dilution
                    problems += self.problems(
                        in: session.resolvedPhases(),
                        "\(paper.id) + \(stopBath.id) \(dilution.ratio)"
                    )
                }
            }

            for fixer in DarkroomCatalog.fixers where fixer.isApplicable(for: paper) {
                for dilution in fixer.dilutions where dilution.isApplicable(for: paper, chemical: fixer) {
                    var session = base
                    session.fixer = fixer
                    session.fixerDilution = dilution
                    problems += self.problems(
                        in: session.resolvedPhases(),
                        "\(paper.id) + \(fixer.id) \(dilution.ratio)"
                    )
                }
            }
        }

        assertNoProblems(problems)
    }

    // MARK: - Optional baths

    func testEveryCombinationOfOptionalBathsKeepsTheProcessInOrder() throws {
        typealias Bath = (chemical: Chemical, dilution: ChemicalDilution)
        func options(_ chemicals: [Chemical]) -> [Bath?] {
            [nil] + chemicals.flatMap { chemical in
                chemical.dilutions.map { Bath(chemical, $0) }
            }
        }

        var problems: [String] = []
        var combinations = 0
        let washAids = options(DarkroomCatalog.washAids)
        let stabilizers = options(DarkroomCatalog.stabilizers)
        let wettingAgents = options(DarkroomCatalog.wettingAgents)

        for paper in papers {
            let base = try baseSession(for: paper)
            let toners = options(DarkroomCatalog.toners.filter { $0.isApplicable(for: paper) })

            for toner in toners {
                for manualContinue in toner == nil ? [true] : [true, false] {
                    for washAid in washAids {
                        for stabilizer in stabilizers {
                            for wettingAgent in wettingAgents {
                                combinations += 1
                                var session = base
                                session.isToningEnabled = toner != nil
                                session.toner = toner?.chemical
                                session.tonerDilution = toner?.dilution
                                session.isToningManualContinue = manualContinue
                                session.isWashAidEnabled = washAid != nil
                                session.washAid = washAid?.chemical
                                session.washAidDilution = washAid?.dilution
                                session.isStabilizingEnabled = stabilizer != nil
                                session.stabilizer = stabilizer?.chemical
                                session.stabilizerDilution = stabilizer?.dilution
                                session.isWettingAgentEnabled = wettingAgent != nil
                                session.wettingAgent = wettingAgent?.chemical
                                session.wettingAgentDilution = wettingAgent?.dilution

                                let context = [
                                    paper.id,
                                    toner.map { "toner \($0.chemical.id) \($0.dilution.ratio) manual=\(manualContinue)" },
                                    washAid.map { "wash aid \($0.chemical.id) \($0.dilution.ratio)" },
                                    stabilizer.map { "stabilizer \($0.chemical.id) \($0.dilution.ratio)" },
                                    wettingAgent.map { "wetting agent \($0.chemical.id)" }
                                ].compactMap { $0 }.joined(separator: " + ")

                                let phases = session.resolvedPhases()
                                problems += self.problems(in: phases, context)

                                let expectsWashAid = washAid != nil && paper.type == .fiberBased
                                if contains(.washAid, in: phases) != expectsWashAid {
                                    problems.append("\(context): wash aid step present=\(!expectsWashAid)")
                                }
                                if contains(.toning, in: phases) != (toner != nil) {
                                    problems.append("\(context): toning step present=\(toner == nil)")
                                }
                                let expectsBleach = toner?.dilution.bleach != nil
                                if contains(.bleach, in: phases) != expectsBleach
                                    || contains(.washAfterBleach, in: phases) != expectsBleach {
                                    problems.append("\(context): bleach steps do not match the toner")
                                }
                                if toner != nil, !contains(.washAfterToning, in: phases) {
                                    problems.append("\(context): nothing washes the toner out")
                                }

                                let waitsInToner = phases.first { $0.phase == .toning }?.requiresManualContinue ?? false
                                let expectsWait = manualContinue && toner?.dilution.timeRules.isEmpty == true
                                if waitsInToner != expectsWait {
                                    problems.append("\(context): toning waits for a tap=\(waitsInToner)")
                                }

                                if contains(.stabilizing, in: phases) != (stabilizer != nil) {
                                    problems.append("\(context): stabilizer step present=\(stabilizer == nil)")
                                }
                                if stabilizer != nil, phases.last?.phase != .stabilizing {
                                    problems.append("\(context): the stabilizer is not the last bath")
                                }

                                let expectsWettingAgent = wettingAgent != nil && stabilizer == nil
                                if contains(.wettingAgent, in: phases) != expectsWettingAgent {
                                    problems.append("\(context): wetting agent step present=\(!expectsWettingAgent)")
                                }
                                if expectsWettingAgent, phases.last?.phase != .wettingAgent {
                                    problems.append("\(context): the wetting agent is not the last bath")
                                }
                                if stabilizer == nil, wettingAgent == nil,
                                   phases.last?.phase != (toner == nil ? .wash : .washAfterToning) {
                                    problems.append("\(context): does not end with the final wash")
                                }

                                // A test strip is judged and thrown away: required baths only.
                                let strip = session.testStripRunSession().resolvedPhases(forTestStrip: true)
                                if strip.map(\.phase) != [.developer, .transferToStopBath, .stopBath, .transferToFixer, .fixer] {
                                    problems.append("\(context): test strip runs \(strip.map(\.phase.rawValue))")
                                }
                            }
                        }
                    }
                }
            }
        }

        XCTAssertGreaterThan(combinations, 1_000, "The sweep should cover the catalog, not a handful of items")
        assertNoProblems(problems)
    }

    func testEveryPaperCanBeTonedStabilizedAndRinsed() {
        var problems: [String] = []

        for paper in papers {
            if !DarkroomCatalog.toners.contains(where: { $0.isApplicable(for: paper) }) {
                problems.append("\(paper.id): no toner is offered")
            }
            if !DarkroomCatalog.stabilizers.contains(where: { $0.isApplicable(for: paper) }) {
                problems.append("\(paper.id): no stabilizer is offered")
            }
            if !DarkroomCatalog.wettingAgents.contains(where: { $0.isApplicable(for: paper) }) {
                problems.append("\(paper.id): no wetting agent is offered")
            }
            if paper.type == .fiberBased,
               !DarkroomCatalog.washAids.contains(where: { $0.isApplicable(for: paper) }) {
                problems.append("\(paper.id): no wash aid is offered")
            }
        }

        assertNoProblems(problems)
    }

    // MARK: - Times

    /// Every time the setup screen can show, at every temperature its wheel offers and
    /// a little beyond both ends.
    func testEveryTimeRangeIsPositiveAndItsRecommendedTimeLiesInsideIt() {
        var problems: [String] = []
        var checked = 0

        for paper in papers {
            for chemical in DarkroomCatalog.chemicals {
                for dilution in chemical.dilutions where !dilution.timeRules.isEmpty {
                    let offered = dilution.availableTemperatures(for: paper, chemical: chemical)
                    if offered.isEmpty {
                        problems.append("\(paper.id) + \(chemical.id) \(dilution.ratio): no temperature to choose")
                        continue
                    }
                    if offered != offered.sorted() || Set(offered).count != offered.count {
                        problems.append("\(paper.id) + \(chemical.id) \(dilution.ratio): temperatures \(offered)")
                    }

                    let documented = dilution.documentedTemperatures(for: paper, chemical: chemical)
                    if !Set(documented).isSubset(of: Set(offered)) {
                        problems.append(
                            "\(paper.id) + \(chemical.id) \(dilution.ratio): datasheet temperature not on the wheel"
                        )
                    }

                    let probes = offered
                        + [offered[0] - 5, offered[offered.count - 1] + 5]
                        + zip(offered, offered.dropFirst()).map { ($0 + $1) / 2 }

                    for temperature in probes {
                        checked += 1
                        let range = dilution.timeRange(for: paper, temperatureCelsius: temperature, chemical: chemical)
                        let context = "\(paper.id) + \(chemical.id) \(dilution.ratio) at \(temperature) °C"

                        if !(range.minimum.isFinite && range.maximum.isFinite) || range.minimum <= 0 {
                            problems.append("\(context): range \(range.minimum)–\(range.maximum)")
                        }
                        if range.minimum > range.maximum {
                            problems.append("\(context): minimum \(range.minimum) above maximum \(range.maximum)")
                        }
                        if range.recommended < range.minimum || range.recommended > range.maximum {
                            problems.append(
                                "\(context): recommended \(range.recommended) outside \(range.minimum)–\(range.maximum)"
                            )
                        }
                        if range.displayText.isEmpty {
                            problems.append("\(context): nothing to show")
                        }
                    }
                }
            }
        }

        XCTAssertGreaterThan(checked, 1_000)
        assertNoProblems(problems)
    }

    /// A warmer developer never needs longer. A rule typed into the wrong temperature
    /// row would show up here.
    func testDevelopmentNeverGetsLongerInAWarmerBath() {
        var problems: [String] = []

        for paper in papers {
            for developer in DarkroomCatalog.developers where developer.isApplicable(for: paper) {
                for dilution in developer.dilutions where dilution.isApplicable(for: paper, chemical: developer) {
                    let temperatures = dilution.availableTemperatures(for: paper, chemical: developer)
                    let times = temperatures.map {
                        dilution.timeRange(for: paper, temperatureCelsius: $0, chemical: developer).recommended
                    }

                    for (index, pair) in zip(times, times.dropFirst()).enumerated() where pair.1 > pair.0 {
                        problems.append(
                            "\(paper.id) + \(developer.id) \(dilution.ratio): "
                                + "\(pair.0) s at \(temperatures[index]) °C but \(pair.1) s at \(temperatures[index + 1]) °C"
                        )
                    }
                }
            }
        }

        assertNoProblems(problems)
    }

    func testEveryPaperWashesForAPositiveTimeAtAnyWaterTemperature() {
        var problems: [String] = []

        for paper in papers {
            var previous: TimeInterval?
            for temperature in stride(from: 0.0, through: 40.0, by: 1.0) {
                let duration = paper.washDuration(for: temperature)
                if !duration.isFinite || duration <= 0 {
                    problems.append("\(paper.id): wash \(duration) s at \(temperature) °C")
                }
                // Warmer water never washes slower.
                if let previous, duration > previous {
                    problems.append("\(paper.id): wash gets longer at \(temperature) °C (\(previous) → \(duration) s)")
                }
                previous = duration
            }
        }

        assertNoProblems(problems)
    }

    // MARK: - Dilutions, mixing, capacity

    func testDilutionsOfAChemicalAreDistinctAndCanBeMixed() {
        var problems: [String] = []

        for chemical in DarkroomCatalog.chemicals {
            let ratios = chemical.dilutions.map(\.normalizedRatio)
            if Set(ratios).count != ratios.count {
                // The usage ledger and saved presets tell dilutions apart by this.
                problems.append("\(chemical.id): two dilutions share a ratio \(ratios)")
            }

            for dilution in chemical.dilutions {
                let context = "\(chemical.id) \(dilution.ratio)"
                // Used as it comes: "stock", "working solution", or a ratio with no
                // water such as "1+0".
                let pieces = dilution.normalizedRatio.split(separator: "+", omittingEmptySubsequences: false)
                let parts = pieces.compactMap { Double($0) }
                let isRatio = pieces.count == 2 && parts.count == 2
                if dilution.normalizedRatio.contains("+"), !isRatio || parts[0] <= 0 || parts[1] < 0 {
                    problems.append("\(context): ratio cannot be read as concentrate + water")
                }
                let isUndiluted = !isRatio || parts[1] == 0

                for total in [10, 250, 1_000, 2_500, 20_000] {
                    let mix = dilution.mixComponents(totalMilliliters: total)
                    if mix.chemicalMilliliters + mix.waterMilliliters != total {
                        problems.append("\(context): \(total) ml splits into \(mix.chemicalMilliliters) + \(mix.waterMilliliters)")
                    }
                    if mix.chemicalMilliliters < 0 || mix.waterMilliliters < 0 {
                        problems.append("\(context): negative amount in \(total) ml")
                    }
                    if isUndiluted != (mix.waterMilliliters == 0), total >= 1_000 {
                        problems.append("\(context): \(mix.waterMilliliters) ml of water in \(total) ml")
                    }
                }
            }
        }

        assertNoProblems(problems)
    }

    func testCapacityIsAPercentageFromFullToEmptyForEverySheet() {
        var problems: [String] = []

        for chemical in DarkroomCatalog.chemicals {
            for dilution in chemical.dilutions {
                let context = "\(chemical.id) \(dilution.ratio)"

                if dilution.capacityRules.contains(where: { !($0.squareMetersPerLiter > 0) }) {
                    problems.append("\(context): capacity rule without a positive area")
                }

                let fresh = dilution.capacityPercent(usages: [], workingSolutionLiters: 1)
                if dilution.capacityRules.isEmpty {
                    if fresh != nil { problems.append("\(context): shows a capacity nobody printed") }
                    continue
                }
                if fresh != 100 { problems.append("\(context): a fresh bath shows \(String(describing: fresh)) %") }
                if dilution.capacityPercent(usages: [], workingSolutionLiters: 0) != nil {
                    problems.append("\(context): shows a capacity for an empty tray")
                }

                for paper in papers {
                    let largest = paper.availableSizes.max { $0.areaSquareMeters < $1.areaSquareMeters }

                    for size in paper.availableSizes {
                        let sheet = ChemicalUsageEntry(
                            paperType: paper.type,
                            areaSquareMeters: size.areaSquareMeters,
                            paperID: paper.id
                        )
                        let sheetContext = "\(context) + \(paper.id) \(size.id)"

                        guard let one = dilution.capacityPercent(usages: [sheet], workingSolutionLiters: 1) else {
                            problems.append("\(sheetContext): no percentage")
                            continue
                        }
                        if !(0...100).contains(one) {
                            problems.append("\(sheetContext): \(one) % after one sheet")
                        }

                        // Far more paper than any bath takes: the percentage stops at
                        // zero instead of going negative.
                        guard size.id == largest?.id else { continue }
                        let exhausted = dilution.capacityPercent(
                            usages: Array(repeating: sheet, count: 2_000),
                            workingSolutionLiters: 1
                        )
                        if one < 100, exhausted != 0 {
                            problems.append("\(sheetContext): \(String(describing: exhausted)) % after 2 000 sheets")
                        }
                    }
                }
            }
        }

        assertNoProblems(problems)
    }

    /// A capacity the maker prints for one paper only (Fomatol PW for Fomatone and
    /// Retrobrom) must name a paper that exists and carry that paper's own type.
    func testCapacityRulesForASinglePaperNameARealPaperOfTheSameType() {
        var problems: [String] = []

        for chemical in DarkroomCatalog.chemicals {
            for dilution in chemical.dilutions {
                for rule in dilution.capacityRules {
                    guard let paperID = rule.paperID else { continue }
                    let context = "\(chemical.id) \(dilution.ratio) capacity for \(paperID)"

                    guard let paper = DarkroomCatalog.paper(id: paperID) else {
                        problems.append("\(context): no such paper")
                        continue
                    }
                    if paper.type != rule.paperType {
                        problems.append("\(context): rule says \(rule.paperType.rawValue), paper is \(paper.type.rawValue)")
                    }
                }
            }
        }

        assertNoProblems(problems)
    }

    // MARK: - Sizes

    func testEveryPaperSizeIsARealSheetAndAppearsOnce() {
        var problems: [String] = []

        for paper in papers {
            let ids = paper.availableSizes.map(\.id)
            if Set(ids).count != ids.count {
                problems.append("\(paper.id): a size is listed twice \(ids)")
            }

            for size in paper.availableSizes {
                let context = "\(paper.id) \(size.id)"
                if !(size.widthCentimeters > 0 && size.heightCentimeters > 0) {
                    problems.append("\(context): not a positive size")
                }
                // Largest sheet any maker cuts is well under 1.1 × 1.5 m.
                if size.widthCentimeters > 110 || size.heightCentimeters > 150 {
                    problems.append("\(context): implausibly large")
                }
                if size.widthCentimeters > size.heightCentimeters {
                    problems.append("\(context): listed long side first, unlike the rest")
                }
                if size.displayName.isEmpty || size.displayName(in: .inches).isEmpty {
                    problems.append("\(context): no label")
                }
            }
        }

        assertNoProblems(problems)
    }

    // MARK: - Storing a setup

    /// A setup with everything switched on has to come back from storage exactly as it
    /// went in (presets, the sheets kept across a relaunch) and survive being rebound
    /// to the catalog unchanged.
    func testAFullSetupOfEveryPaperSurvivesStorageAndACatalogRefresh() throws {
        for paper in papers {
            var session = try baseSession(for: paper)
            session.paperSize = try XCTUnwrap(paper.availableSizes.last)
            session.testStripPaperSize = PaperSize(widthCentimeters: 3, heightCentimeters: 12)
            session.isTestStripWashEnabled = true
            session.developerTemperatureCelsius = 22
            session.developerVolumeMilliliters = 750
            session.transferAfterFixerDuration = 17
            session.washTemperatureCelsius = 15
            session.phaseDurationOverrides = [.developer: 95, .wash: 240, .wettingAgent: 30]

            if let toner = DarkroomCatalog.toners.first(where: { $0.isApplicable(for: paper) }) {
                session.isToningEnabled = true
                session.isToningManualContinue = false
                session.toner = toner
                session.tonerDilution = toner.preferredDilution(for: paper)
            }
            if let washAid = DarkroomCatalog.washAids.first {
                session.isWashAidEnabled = true
                session.washAid = washAid
                session.washAidDilution = washAid.preferredDilution(for: paper)
            }
            if let wettingAgent = DarkroomCatalog.wettingAgents.first {
                session.isWettingAgentEnabled = true
                session.wettingAgent = wettingAgent
                session.wettingAgentDilution = wettingAgent.preferredDilution(for: paper)
            }
            if let stabilizer = DarkroomCatalog.stabilizers.first {
                session.stabilizer = stabilizer
                session.stabilizerDilution = stabilizer.preferredDilution(for: paper)
            }

            let decoded = try JSONDecoder().decode(
                DevelopmentSession.self,
                from: try JSONEncoder().encode(session)
            )

            XCTAssertEqual(decoded, session, paper.id)
            XCTAssertEqual(decoded.resolvedPhases(), session.resolvedPhases(), paper.id)
            XCTAssertEqual(DarkroomCatalog.refreshed(decoded), session, paper.id)
        }
    }

    // MARK: - The catalog file the app loads

    /// Reads only, so it also runs where the export test cannot write the file back:
    /// the JSON inside the app has to be the catalog the Swift sources describe.
    func testBundledCatalogFileMatchesTheSwiftSources() throws {
        let url = try XCTUnwrap(
            Bundle.main.url(forResource: DarkroomCatalogLoader.fileName, withExtension: "json"),
            "DarkroomCatalog.json is missing from the app bundle"
        )
        let bundled = try JSONDecoder().decode(DarkroomCatalogFile.self, from: Data(contentsOf: url))

        XCTAssertEqual(bundled.schemaVersion, DarkroomCatalogFile.supportedSchemaVersion)
        XCTAssertTrue(bundled.isUsable)
        XCTAssertFalse(bundled.revision.isEmpty)

        XCTAssertEqual(bundled.papers.map(\.id), PaperCatalog.all.map(\.id))
        XCTAssertEqual(bundled.chemicals.map(\.id), ChemicalCatalog.all.map(\.id))
        for (fromFile, fromSource) in zip(bundled.papers, PaperCatalog.all) {
            XCTAssertEqual(fromFile, fromSource, "Paper \(fromSource.id) differs between the JSON and PaperCatalog.swift")
        }
        for (fromFile, fromSource) in zip(bundled.chemicals, ChemicalCatalog.all) {
            XCTAssertEqual(fromFile, fromSource, "Chemical \(fromSource.id) differs between the JSON and ChemicalCatalog.swift")
        }
    }

    /// The running app must be using that file, not the embedded fallback.
    func testTheAppRunsOnTheBundledCatalogFile() {
        XCTAssertNotEqual(DarkroomCatalog.revision, "embedded")
        XCTAssertEqual(DarkroomCatalog.papers, PaperCatalog.all)
        XCTAssertEqual(DarkroomCatalog.chemicals, ChemicalCatalog.all)
    }
}
