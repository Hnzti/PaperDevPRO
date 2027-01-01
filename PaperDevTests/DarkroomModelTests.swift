import XCTest
@testable import PaperDev

final class DarkroomModelTests: XCTestCase {
    func testPaperSizeIdentityIgnoresFloatingPointNoise() {
        let fromCatalog = PaperSize(widthCentimeters: 7.62, heightCentimeters: 25.4)
        let fromInches = PaperSize(widthCentimeters: 3 * 2.54, heightCentimeters: 10 * 2.54)

        XCTAssertEqual(fromCatalog.id, fromInches.id)
        XCTAssertNotEqual(
            fromCatalog.id,
            PaperSize(widthCentimeters: 7.63, heightCentimeters: 25.4).id
        )
    }

    func testInchCutsKeepTheManualUnitAndDoNotCollideWithMetricCuts() {
        let eightByTen = PaperSize.inches(width: 8, height: 10)
        let thirteenByEighteen = PaperSize(widthCentimeters: 13, heightCentimeters: 18)

        XCTAssertEqual(eightByTen.nativeUnit, .inches)
        XCTAssertTrue(eightByTen.displayName.hasSuffix("in"))
        XCTAssertTrue(eightByTen.displayName.contains("8"))
        XCTAssertTrue(eightByTen.displayName.contains("10"))
        XCTAssertTrue(thirteenByEighteen.displayName.hasSuffix("cm"))
        XCTAssertNotEqual(eightByTen.id, thirteenByEighteen.id)

        let fiveBySeven = PaperSize.inches(width: 5, height: 7)
        XCTAssertNotEqual(
            fiveBySeven.id,
            PaperSize(widthCentimeters: 13, heightCentimeters: 18).id
        )
    }

    func testWashDurationFallsBackToLongestRuleBelowTheColdestRule() {
        let paper = Paper(
            id: "test",
            manufacturer: "Test",
            name: "Test",
            type: .fiberBased,
            availableSizes: [PaperSize(widthCentimeters: 10, heightCentimeters: 15)],
            washRules: [
                WashRule(minimumTemperatureCelsius: 5, duration: 600),
                WashRule(minimumTemperatureCelsius: 20, duration: 300)
            ]
        )

        XCTAssertEqual(paper.washDuration(for: 20), 600)
        // 2 °C is below every rule – must not report "no wash needed".
        XCTAssertEqual(paper.washDuration(for: 2), 600)
    }

    func testTimeRangeInterpolatesBetweenTemperatures() {
        let interpolated = TimeRange.interpolate(
            from: TimeRange(seconds: 100),
            at: 20,
            to: TimeRange(seconds: 50),
            at: 30,
            targetTemperature: 25
        )

        XCTAssertEqual(interpolated.recommended, 75)
    }

    func testMixComponentsSplitsByRatio() {
        XCTAssertEqual(
            ChemicalDilution(ratio: "1+9").mixComponents(totalMilliliters: 1_000),
            DilutionMix(chemicalMilliliters: 100, waterMilliliters: 900)
        )
        XCTAssertEqual(
            ChemicalDilution(ratio: "stock").mixComponents(totalMilliliters: 500),
            DilutionMix(chemicalMilliliters: 500, waterMilliliters: 0)
        )
        // Spacing must not change the mix.
        XCTAssertEqual(
            ChemicalDilution(ratio: "1 + 4").mixComponents(totalMilliliters: 1_000),
            DilutionMix(chemicalMilliliters: 200, waterMilliliters: 800)
        )
    }

    func testCapacityScalesWithSolutionVolume() {
        let dilution = ChemicalDilution(
            ratio: "1+9",
            capacityRules: [
                ChemicalCapacityRule(paperType: .resinCoated, squareMetersPerLiter: 1)
            ]
        )
        let usage = [ChemicalUsageEntry(paperType: .resinCoated, areaSquareMeters: 1)]

        // 1 m² processed: exhausted in 1 l, half exhausted in 2 l – that is the
        // "topping up revives the bath" rule expressed in percent.
        XCTAssertEqual(dilution.capacityPercent(usages: usage, workingSolutionLiters: 1), 0)
        XCTAssertEqual(dilution.capacityPercent(usages: usage, workingSolutionLiters: 2), 50)
        XCTAssertEqual(dilution.capacityPercent(usages: usage, workingSolutionLiters: 4), 75)
        XCTAssertNil(dilution.capacityPercent(usages: usage, workingSolutionLiters: 0))
    }

    func testRuleSelectionPrefersPaperIdentifierThenType() throws {
        let paper = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomabrom-variant"))
        let developer = try XCTUnwrap(DarkroomCatalog.chemical(id: "foma-fomatol-lqn"))
        let dilution = try XCTUnwrap(developer.dilutions.first)

        // 25 °C is documented for this paper, 27 °C has to be interpolated.
        XCTAssertTrue(
            dilution.isDocumented(
                for: paper,
                temperatureCelsius: 25,
                chemical: developer
            )
        )
        XCTAssertFalse(
            dilution.isDocumented(
                for: paper,
                temperatureCelsius: 27,
                chemical: developer
            )
        )

        let interpolated = dilution.timeRange(
            for: paper,
            temperatureCelsius: 27,
            chemical: developer
        )
        let colder = dilution.timeRange(
            for: paper,
            temperatureCelsius: 25,
            chemical: developer
        )
        let warmer = dilution.timeRange(
            for: paper,
            temperatureCelsius: 30,
            chemical: developer
        )

        XCTAssertLessThan(interpolated.recommended, colder.recommended)
        XCTAssertGreaterThan(interpolated.recommended, warmer.recommended)
    }

    /// A developer of another brand is offered with the general RC / FB time from its
    /// own datasheet, but never with the datasheet seal.
    func testCrossBrandDeveloperIsOfferedWithoutTheSeal() throws {
        let fomaPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomabrom"))
        let ilfordPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-fb-classic"))
        let ilfordDeveloper = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-multigrade"))
        let dilution = try XCTUnwrap(ilfordDeveloper.dilutions.first)

        XCTAssertTrue(ilfordDeveloper.isApplicable(for: fomaPaper))
        XCTAssertFalse(ilfordDeveloper.isDocumented(for: fomaPaper))
        XCTAssertTrue(dilution.isApplicable(for: fomaPaper, chemical: ilfordDeveloper))
        XCTAssertFalse(dilution.isDocumented(for: fomaPaper, chemical: ilfordDeveloper))
        XCTAssertFalse(
            dilution.isDocumented(for: fomaPaper, temperatureCelsius: 20, chemical: ilfordDeveloper)
        )
        XCTAssertTrue(dilution.documentedTemperatures(for: fomaPaper, chemical: ilfordDeveloper).isEmpty)

        // Same fiber-base time as on its own brand, which does carry the seal.
        XCTAssertEqual(
            dilution.timeRange(for: fomaPaper, temperatureCelsius: 20, chemical: ilfordDeveloper),
            dilution.timeRange(for: ilfordPaper, temperatureCelsius: 20, chemical: ilfordDeveloper)
        )
        XCTAssertTrue(
            dilution.isDocumented(for: ilfordPaper, temperatureCelsius: 20, chemical: ilfordDeveloper)
        )

        // Foma developers only list Foma papers, so there is no general time to offer.
        let fomaDeveloper = try XCTUnwrap(DarkroomCatalog.chemical(id: "foma-fomatol-lqn"))
        XCTAssertFalse(fomaDeveloper.isApplicable(for: ilfordPaper))

        let first = dilution.timeRange(
            for: fomaPaper,
            temperatureCelsius: 20,
            chemical: ilfordDeveloper
        )
        let second = dilution.timeRange(
            for: fomaPaper,
            temperatureCelsius: 20,
            chemical: ilfordDeveloper
        )

        XCTAssertEqual(first, second)
    }

    /// Stop bath and fixer work on the base (RC / FB), not on the emulsion, so their
    /// datasheet times hold – seal included – for a paper of any brand.
    func testStopBathAndFixerIgnorePaperBrand() throws {
        let fomaPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomaspeed-variant"))
        let ilfordPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-fb-classic"))

        let ilfordStop = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-ilfostop"))
        let ilfordFixer = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-rapid-fixer"))
        let fomaStop = try XCTUnwrap(DarkroomCatalog.chemical(id: "foma-fomacitro"))
        let fomaFixer = try XCTUnwrap(DarkroomCatalog.chemical(id: "foma-fomafix"))

        for chemical in [ilfordStop, ilfordFixer] {
            XCTAssertTrue(chemical.isApplicable(for: fomaPaper), chemical.id)
            XCTAssertTrue(chemical.isDocumented(for: fomaPaper), chemical.id)
        }
        for chemical in [fomaStop, fomaFixer] {
            XCTAssertTrue(chemical.isApplicable(for: ilfordPaper), chemical.id)
            XCTAssertTrue(chemical.isDocumented(for: ilfordPaper), chemical.id)
        }

        // Ilford Rapid Fixer 1+4 on an RC paper is 30 s whoever made the paper.
        let rapidFixer = try XCTUnwrap(ilfordFixer.dilutions.first { $0.ratio == "1+4" })
        XCTAssertEqual(
            rapidFixer.timeRange(for: fomaPaper, temperatureCelsius: 20, chemical: ilfordFixer).recommended,
            30
        )
        XCTAssertTrue(
            rapidFixer.isDocumented(for: fomaPaper, temperatureCelsius: 20, chemical: ilfordFixer)
        )
    }

    func testEstimatedFlagSurvivesEncodingAndOldDataDecodesAsNotEstimated() throws {
        let rule = ProcessingTimeRule(
            paperType: .resinCoated,
            temperatureCelsius: 20,
            timeRange: TimeRange(seconds: 90),
            isEstimated: true
        )

        let encoded = try JSONEncoder().encode(rule)
        let decoded = try JSONDecoder().decode(ProcessingTimeRule.self, from: encoded)
        XCTAssertTrue(decoded.isEstimated)

        let legacy = Data(
            #"{"paperType":"RC","temperatureCelsius":20,"timeRange":{"minimum":90,"maximum":90}}"#.utf8
        )
        let legacyDecoded = try JSONDecoder().decode(ProcessingTimeRule.self, from: legacy)
        XCTAssertFalse(legacyDecoded.isEstimated)
    }

    func testTestStripPhasesSkipWashByDefaultAndEndAfterFixer() {
        let session = DarkroomCatalog.defaultSession
        XCTAssertFalse(session.isTestStripWashEnabled)

        let stripPhases = session.resolvedPhases(forTestStrip: true).map(\.phase)
        XCTAssertEqual(stripPhases.last, .fixer)
        XCTAssertFalse(stripPhases.contains(.transferToWash))
        XCTAssertFalse(stripPhases.contains(.wash))
        XCTAssertFalse(stripPhases.contains(.toning))

        let paperPhases = session.resolvedPhases().map(\.phase)
        XCTAssertTrue(paperPhases.contains(.transferToWash))
        XCTAssertTrue(paperPhases.contains(.wash))
    }

    func testTestStripPhasesIncludeWashWhenEnabled() {
        var session = DarkroomCatalog.defaultSession
        session.isTestStripWashEnabled = true

        let stripPhases = session.resolvedPhases(forTestStrip: true).map(\.phase)
        XCTAssertTrue(stripPhases.contains(.transferToWash))
        XCTAssertTrue(stripPhases.contains(.wash))
    }

    func testTestStripRunSessionTurnsOffToningWhenWashIsSkipped() throws {
        var session = DarkroomCatalog.defaultSession
        session.isToningEnabled = true
        session.toner = try XCTUnwrap(DarkroomCatalog.toners.first)
        session.tonerDilution = session.toner?.dilutions.first

        let strip = session.testStripRunSession()
        XCTAssertFalse(strip.isToningEnabled)
        XCTAssertFalse(strip.resolvedPhases(forTestStrip: true).map(\.phase).contains(.toning))
    }

    func testToningPhasesUseDatasheetTimeAndAddWashAfterToning() throws {
        var session = DarkroomCatalog.defaultSession
        let toner = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-harman-selenium"))
        let archival = try XCTUnwrap(toner.dilutions.first { $0.ratio == "1+20" })
        session.isToningEnabled = true
        session.toner = toner
        session.tonerDilution = archival
        session.toningTemperatureCelsius = 20
        session.toningDuration = 300
        session.paper = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-rc-deluxe"))

        let phases = session.resolvedPhases()
        XCTAssertEqual(phases.map(\.phase).suffix(5), [
            .wash,
            .transferToToning,
            .toning,
            .transferToWashAfterToning,
            .washAfterToning
        ])

        let toning = try XCTUnwrap(phases.first { $0.phase == .toning })
        XCTAssertEqual(toning.duration, 180)
        let washAfter = try XCTUnwrap(phases.first { $0.phase == .washAfterToning })
        XCTAssertEqual(washAfter.duration, 2 * 60)
        XCTAssertFalse(toning.requiresManualContinue)
    }

    func testVisualToningWaitsForManualContinueByDefault() throws {
        var session = DarkroomCatalog.defaultSession
        let toner = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-harman-selenium"))
        session.isToningEnabled = true
        session.toner = toner
        session.tonerDilution = try XCTUnwrap(toner.dilutions.first { $0.ratio == "1+3" })
        XCTAssertTrue(session.isToningManualContinue)

        let toning = try XCTUnwrap(session.resolvedPhases().first { $0.phase == .toning })
        XCTAssertTrue(toning.requiresManualContinue)
        XCTAssertEqual(toning.duration, 0)
    }

    func testVisualToningUsesThreeMinutesWhenManualContinueIsOff() throws {
        var session = DarkroomCatalog.defaultSession
        let toner = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-harman-selenium"))
        session.isToningEnabled = true
        session.toner = toner
        session.tonerDilution = try XCTUnwrap(toner.dilutions.first { $0.ratio == "1+3" })
        session.isToningManualContinue = false

        let toning = try XCTUnwrap(session.resolvedPhases().first { $0.phase == .toning })
        XCTAssertFalse(toning.requiresManualContinue)
        XCTAssertEqual(toning.duration, 180)
    }

    func testPaperRunWithoutToningDoesNotAddToningPhases() {
        let session = DarkroomCatalog.defaultSession
        XCTAssertFalse(session.isToningEnabled)
        let phases = session.resolvedPhases().map(\.phase)
        XCTAssertFalse(phases.contains(.transferToToning))
        XCTAssertFalse(phases.contains(.toning))
        XCTAssertFalse(phases.contains(.washAfterToning))
        XCTAssertEqual(phases.last, .wash)
    }
}
