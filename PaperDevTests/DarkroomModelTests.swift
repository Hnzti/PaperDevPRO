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

    // MARK: - Wash aid

    private func fiberSession(
        paperID: String,
        washAidID: String,
        ratio: String? = nil
    ) throws -> DevelopmentSession {
        var session = DarkroomCatalog.defaultSession
        session.paper = try XCTUnwrap(DarkroomCatalog.paper(id: paperID))
        let washAid = try XCTUnwrap(DarkroomCatalog.chemical(id: washAidID))
        session.isWashAidEnabled = true
        session.washAid = washAid
        session.washAidDilution = try XCTUnwrap(
            ratio.map { wanted in washAid.dilutions.first { $0.ratio == wanted } } ?? washAid.dilutions.first
        )
        session.washTemperatureCelsius = 20
        return session
    }

    /// Kodak: no timed rinse, 3 minutes in the bath, then 20 minutes instead of Fomabrom's 30.
    func testWashAidGoesBetweenFixerAndWashOnFiberPaper() throws {
        var session = try fiberSession(paperID: "foma-fomabrom", washAidID: "kodak-hypo-clearing-agent")
        session.transferAfterFixerDuration = 8
        XCTAssertEqual(session.paper.washDuration(for: 20), 30 * 60)

        let phases = session.resolvedPhases()
        XCTAssertEqual(phases.map(\.phase), [
            .developer, .transferToStopBath, .stopBath, .transferToFixer, .fixer,
            .transferToWashAid, .washAid, .transferToWash, .wash
        ])
        XCTAssertEqual(phases.suffix(4).map(\.duration), [8, 180, 8, 20 * 60])
        XCTAssertTrue(ProcessPhase.transferToWashAid.isTransfer)
        XCTAssertTrue(ProcessPhase.transferToRinse.isTransfer)
        XCTAssertFalse(ProcessPhase.washAid.isTransfer)
        XCTAssertFalse(ProcessPhase.rinse.isTransfer)
    }

    private func withFixer(
        _ session: DevelopmentSession,
        fixerID: String,
        ratio: String
    ) throws -> DevelopmentSession {
        var session = session
        let fixer = try XCTUnwrap(DarkroomCatalog.chemical(id: fixerID))
        session.fixer = fixer
        session.fixerDilution = try XCTUnwrap(fixer.dilutions.first { $0.ratio == ratio })
        return session
    }

    /// ILFORD's standard sequence for its own fiber-base papers: wash 5, WASHAID 10,
    /// final wash 20 (technical information "ILFOSTOP, ILFOTOL, WASHAID").
    func testIlfordWashaidAddsTheFirstWashAndShortensTheFinalOneOnIlfordPaper() throws {
        let session = try withFixer(
            fiberSession(paperID: "ilford-multigrade-fb-classic", washAidID: "ilford-washaid"),
            fixerID: "foma-fomafix",
            ratio: "1+5"
        )
        XCTAssertEqual(session.paper.washDuration(for: 20), 45 * 60)

        let phases = session.resolvedPhases()
        XCTAssertEqual(phases.map(\.phase).suffix(6), [
            .transferToRinse, .rinse, .transferToWashAid, .washAid, .transferToWash, .wash
        ])
        XCTAssertEqual(phases.first { $0.phase == .rinse }?.duration, 5 * 60)
        XCTAssertEqual(phases.first { $0.phase == .washAid }?.duration, 10 * 60)
        XCTAssertEqual(phases.last?.duration, 20 * 60)
    }

    /// The 5 minute final wash is ILFORD's optimum permanence sequence, which fixes in
    /// RAPID FIXER or HYPAM 1+4. Any other fixer bath keeps the standard 20 minutes.
    func testIlfordFiveMinuteWashNeedsRapidFixerOrHypamAtOnePlusFour() throws {
        let base = try fiberSession(paperID: "ilford-multigrade-fb-classic", washAidID: "ilford-washaid")

        for fixerID in ["ilford-rapid-fixer", "ilford-hypam"] {
            let strong = try withFixer(base, fixerID: fixerID, ratio: "1+4")
            XCTAssertEqual(strong.resolvedPhases().last?.duration, 5 * 60, fixerID)
            XCTAssertEqual(strong.resolvedPhases().first { $0.phase == .rinse }?.duration, 5 * 60, fixerID)
            XCTAssertEqual(strong.resolvedPhases().first { $0.phase == .washAid }?.duration, 10 * 60, fixerID)

            let weak = try withFixer(base, fixerID: fixerID, ratio: "1+9")
            XCTAssertEqual(weak.resolvedPhases().last?.duration, 20 * 60, fixerID)
        }

        let kentmere = try withFixer(base, fixerID: "kentmere-fixer", ratio: "1+4")
        XCTAssertEqual(kentmere.resolvedPhases().last?.duration, 20 * 60)

        // Neither time reaches another maker's paper or cold water, whatever the fixer.
        var onFoma = try withFixer(base, fixerID: "ilford-rapid-fixer", ratio: "1+4")
        onFoma.paper = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomabrom"))
        XCTAssertEqual(onFoma.resolvedPhases().last?.duration, 30 * 60)

        var cold = try withFixer(base, fixerID: "ilford-rapid-fixer", ratio: "1+4")
        cold.washTemperatureCelsius = 15
        XCTAssertEqual(cold.resolvedPhases().last?.duration, 45 * 60)
    }

    /// ILFORD states its shortened wash for its own papers at 18–24 °C. Outside that
    /// the paper's own wash time stays – it is never guessed shorter.
    func testIlfordShortWashDoesNotReachOtherBrandsOrColdWater() throws {
        let onFoma = try fiberSession(paperID: "foma-fomabrom", washAidID: "ilford-washaid")
        XCTAssertEqual(onFoma.resolvedPhases().last?.duration, 30 * 60)
        XCTAssertEqual(onFoma.resolvedPhases().first { $0.phase == .washAid }?.duration, 10 * 60)

        var cold = try fiberSession(paperID: "ilford-multigrade-fb-classic", washAidID: "ilford-washaid")
        cold.washTemperatureCelsius = 15
        XCTAssertEqual(cold.resolvedPhases().last?.duration, 45 * 60)
    }

    func testAdoxThioClearHalvesThePaperWash() throws {
        var session = try fiberSession(paperID: "foma-fomabrom", washAidID: "adox-thio-clear-eco")
        XCTAssertEqual(session.resolvedPhases().first { $0.phase == .washAid }?.duration, 90)
        XCTAssertEqual(session.resolvedPhases().last?.duration, 15 * 60)
        XCTAssertFalse(session.resolvedPhases().map(\.phase).contains(.rinse))

        session.washTemperatureCelsius = 10
        XCTAssertEqual(session.paper.washDuration(for: 10), 45 * 60)
        XCTAssertEqual(session.resolvedPhases().last?.duration, 22.5 * 60)
    }

    /// Moersch gives bath times only, so the wash is the paper's own.
    func testMoerschWashAidKeepsThePaperWash() throws {
        let normal = try fiberSession(paperID: "foma-fomabrom", washAidID: "moersch-hca", ratio: "1+9")
        XCTAssertEqual(normal.resolvedPhases().first { $0.phase == .washAid }?.duration, 180)
        XCTAssertEqual(normal.resolvedPhases().last?.duration, 30 * 60)

        let economy = try fiberSession(paperID: "foma-fomabrom", washAidID: "moersch-hca", ratio: "1+19")
        XCTAssertEqual(economy.resolvedPhases().first { $0.phase == .washAid }?.duration, 300)
    }

    /// The shortened wash can never come out longer than the paper's own wash.
    func testWashAidNeverLengthensTheWash() throws {
        let paper = Paper(
            id: "test-quick-fiber",
            manufacturer: "Test",
            name: "Quick FB",
            type: .fiberBased,
            availableSizes: [],
            washRules: [WashRule(duration: 10 * 60)]
        )
        let kodak = try XCTUnwrap(DarkroomCatalog.chemical(id: "kodak-hypo-clearing-agent"))
        let dilution = try XCTUnwrap(kodak.dilutions.first)

        XCTAssertEqual(
            dilution.washDurationAfterWashAid(for: paper, waterTemperatureCelsius: 20, chemical: kodak),
            10 * 60
        )
    }

    func testWashAidIsIgnoredOnResinCoatedPaper() throws {
        var session = try fiberSession(paperID: "foma-fomabrom", washAidID: "kodak-hypo-clearing-agent")
        session.paper = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-rc-deluxe"))

        XCTAssertTrue(session.isWashAidEnabled)
        XCTAssertNil(session.activeWashAid)
        let phases = session.resolvedPhases()
        XCTAssertFalse(phases.map(\.phase).contains(.washAid))
        XCTAssertEqual(phases.last?.phase, .wash)
        XCTAssertEqual(phases.last?.duration, session.paper.washDuration(for: 20))
    }

    func testTestStripNeverUsesTheWashAid() throws {
        var session = try fiberSession(paperID: "foma-fomabrom", washAidID: "ilford-washaid")
        session.testStripPaper = session.paper
        session.isTestStripWashEnabled = true

        let strip = session.testStripRunSession()
        XCTAssertFalse(strip.isWashAidEnabled)
        let phases = strip.resolvedPhases(forTestStrip: true).map(\.phase)
        XCTAssertFalse(phases.contains(.washAid))
        XCTAssertFalse(phases.contains(.rinse))
        XCTAssertEqual(phases.last, .wash)
        // Even asked directly for a strip, the full session leaves the wash aid out.
        XCTAssertFalse(session.resolvedPhases(forTestStrip: true).map(\.phase).contains(.washAid))
    }

    func testManualWashTimeWinsOverTheWashAidTime() throws {
        var session = try fiberSession(paperID: "foma-fomabrom", washAidID: "kodak-hypo-clearing-agent")
        session.phaseDurationOverrides[.wash] = 25 * 60
        session.phaseDurationOverrides[.washAid] = 240

        XCTAssertEqual(session.resolvedPhases().last?.duration, 25 * 60)
        XCTAssertEqual(session.resolvedPhases().first { $0.phase == .washAid }?.duration, 240)
    }

    /// The wash aid comes before the wash, toning and the stabiliser keep their places after it.
    func testWashAidToningAndStabilizerKeepTheirOrder() throws {
        var session = try fiberSession(paperID: "ilford-multigrade-fb-classic", washAidID: "ilford-washaid")
        let toner = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-harman-selenium"))
        session.isToningEnabled = true
        session.toner = toner
        session.tonerDilution = try XCTUnwrap(toner.dilutions.first { $0.ratio == "1+20" })
        let stabilizer = try XCTUnwrap(DarkroomCatalog.chemical(id: "adox-adostab"))
        session.isStabilizingEnabled = true
        session.stabilizer = stabilizer
        session.stabilizerDilution = stabilizer.dilutions.first

        let phases = session.resolvedPhases().map(\.phase)
        XCTAssertEqual(phases.suffix(12), [
            .transferToRinse, .rinse, .transferToWashAid, .washAid, .transferToWash, .wash,
            .transferToToning, .toning, .transferToWashAfterToning, .washAfterToning,
            .transferToStabilizer, .stabilizing
        ])
        XCTAssertEqual(Set(phases).count, phases.count)
    }

    /// Presets saved before the wash aid existed have none of its keys.
    func testSessionWithoutWashAidKeysDecodesWithWashAidOff() throws {
        var session = try fiberSession(paperID: "foma-fomabrom", washAidID: "moersch-hca", ratio: "1+19")
        session.washAidVolumeMilliliters = 2_000

        let data = try JSONEncoder().encode(session)
        XCTAssertEqual(try JSONDecoder().decode(DevelopmentSession.self, from: data), session)

        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        for key in ["isWashAidEnabled", "washAid", "washAidDilution", "washAidVolumeMilliliters"] {
            XCTAssertNotNil(object.removeValue(forKey: key), key)
        }
        let old = try JSONDecoder().decode(
            DevelopmentSession.self,
            from: JSONSerialization.data(withJSONObject: object)
        )
        XCTAssertFalse(old.isWashAidEnabled)
        XCTAssertNil(old.washAid)
        XCTAssertNil(old.washAidDilution)
        XCTAssertEqual(old.washAidVolumeMilliliters, 1_000)
        XCTAssertEqual(old.resolvedPhases().last?.duration, 30 * 60)
    }

    /// A stored copy of the wash aid without its procedure gets it back from the catalog.
    func testRefreshedSessionRebindsTheWashAidToTheCatalog() throws {
        var session = try fiberSession(paperID: "foma-fomabrom", washAidID: "kodak-hypo-clearing-agent")
        let current = try XCTUnwrap(session.washAid)
        let stale = ChemicalDilution(
            ratio: "1+4",
            timeRules: [
                ProcessingTimeRule(paperType: .fiberBased, temperatureCelsius: 20, timeRange: TimeRange(seconds: 999))
            ]
        )
        session.washAid = Chemical(
            id: current.id,
            manufacturer: current.manufacturer,
            name: current.name,
            role: .washAid,
            dilutions: [stale]
        )
        session.washAidDilution = stale
        XCTAssertEqual(session.resolvedPhases().last?.duration, 30 * 60)

        let refreshed = DarkroomCatalog.refreshed(session)
        XCTAssertEqual(refreshed.washAid, current)
        XCTAssertEqual(refreshed.resolvedPhases().first { $0.phase == .washAid }?.duration, 180)
        XCTAssertEqual(refreshed.resolvedPhases().last?.duration, 20 * 60)
    }

    /// The stabiliser is the optional last bath: after the final wash, nothing after it.
    func testStabilizerIsTheLastBathAfterTheFinalWash() throws {
        var session = DarkroomCatalog.defaultSession
        let stabilizer = try XCTUnwrap(DarkroomCatalog.chemical(id: "adox-adostab"))
        session.isStabilizingEnabled = true
        session.stabilizer = stabilizer
        session.stabilizerDilution = stabilizer.preferredDilution(for: session.paper)
        session.transferAfterWashDuration = 12

        let phases = session.resolvedPhases()
        XCTAssertEqual(phases.map(\.phase).suffix(3), [.wash, .transferToStabilizer, .stabilizing])
        XCTAssertEqual(phases[phases.count - 2].duration, 12)
        XCTAssertEqual(phases[phases.count - 1].duration, 120)
        XCTAssertFalse(phases[phases.count - 1].requiresManualContinue)
        XCTAssertTrue(ProcessPhase.transferToStabilizer.isTransfer)
        XCTAssertFalse(ProcessPhase.stabilizing.isTransfer)
    }

    func testStabilizerFollowsTheWashAfterToning() throws {
        var session = DarkroomCatalog.defaultSession
        session.paper = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-rc-deluxe"))
        let toner = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-harman-selenium"))
        session.isToningEnabled = true
        session.toner = toner
        session.tonerDilution = try XCTUnwrap(toner.dilutions.first { $0.ratio == "1+20" })
        let stabilizer = try XCTUnwrap(DarkroomCatalog.chemical(id: "moersch-lobostab"))
        session.isStabilizingEnabled = true
        session.stabilizer = stabilizer
        session.stabilizerDilution = stabilizer.dilutions.first

        let phases = session.resolvedPhases()
        XCTAssertEqual(phases.map(\.phase).suffix(4), [
            .transferToWashAfterToning,
            .washAfterToning,
            .transferToStabilizer,
            .stabilizing
        ])
        XCTAssertEqual(phases.last?.duration, 60)
    }

    func testStabilizerIsOffByDefaultAndNeedsAChemical() throws {
        var session = DarkroomCatalog.defaultSession
        XCTAssertFalse(session.isStabilizingEnabled)
        XCTAssertFalse(session.resolvedPhases().map(\.phase).contains(.stabilizing))

        // Switched on without a chosen chemical there is nothing to time.
        session.isStabilizingEnabled = true
        XCTAssertFalse(session.resolvedPhases().map(\.phase).contains(.stabilizing))
    }

    func testStabilizerManualTimeOverridesTheDatasheetTime() throws {
        var session = DarkroomCatalog.defaultSession
        let stabilizer = try XCTUnwrap(DarkroomCatalog.chemical(id: "adox-adostab"))
        session.isStabilizingEnabled = true
        session.stabilizer = stabilizer
        session.stabilizerDilution = stabilizer.dilutions.first
        session.phaseDurationOverrides[.stabilizing] = 90

        XCTAssertEqual(session.resolvedPhases().last?.phase, .stabilizing)
        XCTAssertEqual(session.resolvedPhases().last?.duration, 90)
    }

    /// A test strip is thrown away, so it is never stabilised – with or without its wash.
    func testTestStripIsNeverStabilized() throws {
        var session = DarkroomCatalog.defaultSession
        let stabilizer = try XCTUnwrap(DarkroomCatalog.chemical(id: "adox-adostab"))
        session.isStabilizingEnabled = true
        session.stabilizer = stabilizer
        session.stabilizerDilution = stabilizer.dilutions.first

        for washEnabled in [false, true] {
            session.isTestStripWashEnabled = washEnabled
            let strip = session.testStripRunSession()
            XCTAssertFalse(strip.isStabilizingEnabled)
            XCTAssertFalse(strip.resolvedPhases(forTestStrip: true).map(\.phase).contains(.stabilizing))
        }
    }

    /// Presets saved before the stabiliser existed have none of its keys.
    func testSessionWithoutStabilizerKeysDecodesWithStabilizingOff() throws {
        var session = DarkroomCatalog.defaultSession
        let stabilizer = try XCTUnwrap(DarkroomCatalog.chemical(id: "adox-adostab"))
        session.isStabilizingEnabled = true
        session.stabilizer = stabilizer
        session.stabilizerDilution = stabilizer.dilutions.last
        session.stabilizerVolumeMilliliters = 2_000

        let data = try JSONEncoder().encode(session)
        let roundTrip = try JSONDecoder().decode(DevelopmentSession.self, from: data)
        XCTAssertEqual(roundTrip, session)

        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        for key in ["isStabilizingEnabled", "stabilizer", "stabilizerDilution", "stabilizerVolumeMilliliters"] {
            XCTAssertNotNil(object.removeValue(forKey: key), key)
        }
        let old = try JSONDecoder().decode(
            DevelopmentSession.self,
            from: JSONSerialization.data(withJSONObject: object)
        )
        XCTAssertFalse(old.isStabilizingEnabled)
        XCTAssertNil(old.stabilizer)
        XCTAssertNil(old.stabilizerDilution)
        XCTAssertEqual(old.stabilizerVolumeMilliliters, 1_000)
    }

    func testRefreshedSessionRebindsTheStabilizerToTheCatalog() throws {
        var session = DarkroomCatalog.defaultSession
        let current = try XCTUnwrap(DarkroomCatalog.chemical(id: "adox-adostab"))
        let weak = try XCTUnwrap(current.dilutions.first { $0.ratio == "1+40" })
        // A stored copy with an outdated time, as an old preset would hold it.
        let staleDilution = ChemicalDilution(
            ratio: "1+40",
            timeRules: [
                ProcessingTimeRule(paperType: .resinCoated, temperatureCelsius: 20, timeRange: TimeRange(seconds: 999)),
                ProcessingTimeRule(paperType: .fiberBased, temperatureCelsius: 20, timeRange: TimeRange(seconds: 999))
            ]
        )
        session.isStabilizingEnabled = true
        session.stabilizer = Chemical(
            id: current.id,
            manufacturer: current.manufacturer,
            name: current.name,
            role: .stabilizer,
            dilutions: [staleDilution]
        )
        session.stabilizerDilution = staleDilution

        let refreshed = DarkroomCatalog.refreshed(session)
        XCTAssertEqual(refreshed.stabilizer, current)
        XCTAssertEqual(refreshed.stabilizerDilution, weak)
        XCTAssertEqual(refreshed.resolvedPhases().last?.duration, 120)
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
