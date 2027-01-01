import XCTest
@testable import PaperDev

/// Guards the shipped datasheet data. `DarkroomCatalog.defaultSession` traps on an
/// incomplete catalog, so these invariants are what makes that precondition safe.
final class DarkroomCatalogTests: XCTestCase {
    func testCatalogHasEveryRoleAndAtLeastOnePaper() {
        XCTAssertFalse(DarkroomCatalog.papers.isEmpty)
        XCTAssertFalse(DarkroomCatalog.developers.isEmpty)
        XCTAssertFalse(DarkroomCatalog.stopBaths.isEmpty)
        XCTAssertFalse(DarkroomCatalog.fixers.isEmpty)
    }

    func testPaperIdentifiersAreUnique() {
        let identifiers = DarkroomCatalog.papers.map(\.id)
        XCTAssertEqual(identifiers.count, Set(identifiers).count)
    }

    func testChemicalIdentifiersAreUnique() {
        let identifiers = DarkroomCatalog.chemicals.map(\.id)
        XCTAssertEqual(identifiers.count, Set(identifiers).count)
    }

    func testEveryPaperHasSizesAndWashRules() {
        for paper in DarkroomCatalog.papers {
            XCTAssertFalse(paper.availableSizes.isEmpty, paper.id)
            XCTAssertFalse(paper.washRules.isEmpty, paper.id)

            for size in paper.availableSizes {
                XCTAssertGreaterThan(size.widthCentimeters, 0, paper.id)
                XCTAssertGreaterThan(size.heightCentimeters, 0, paper.id)
            }
        }
    }

    func testEveryChemicalHasAtLeastOneDilution() {
        for chemical in DarkroomCatalog.chemicals {
            XCTAssertFalse(chemical.dilutions.isEmpty, chemical.id)
        }
    }

    func testRulesOnlyReferenceKnownPapers() {
        let knownPapers = Set(DarkroomCatalog.papers.map(\.id))

        for chemical in DarkroomCatalog.chemicals {
            for dilution in chemical.dilutions {
                for rule in dilution.timeRules {
                    if let paperID = rule.paperID {
                        XCTAssertTrue(knownPapers.contains(paperID), "\(chemical.id): \(paperID)")
                    }
                    XCTAssertGreaterThan(rule.timeRange.minimum, 0, chemical.id)
                    XCTAssertLessThanOrEqual(rule.timeRange.minimum, rule.timeRange.maximum, chemical.id)
                }

                for rule in dilution.capacityRules {
                    if let paperID = rule.paperID {
                        XCTAssertTrue(knownPapers.contains(paperID), "\(chemical.id): \(paperID)")
                    }
                    XCTAssertGreaterThan(rule.squareMetersPerLiter, 0, chemical.id)
                }
            }
        }
    }

    func testDefaultSessionUsesFirstPaperAndFirstSize() {
        let session = DarkroomCatalog.defaultSession
        XCTAssertEqual(session.paper.id, DarkroomCatalog.papers.first?.id)
        XCTAssertEqual(session.paperSize.id, DarkroomCatalog.papers.first?.availableSizes.first?.id)
        XCTAssertFalse(session.resolvedPhases().isEmpty)
    }

    func testRefreshedSessionRebindsToCatalogButKeepsUserChoices() throws {
        var stored = DarkroomCatalog.defaultSession
        let customSize = PaperSize(widthCentimeters: 2.5, heightCentimeters: 10)
        stored.paperSize = customSize
        stored.developerTemperatureCelsius = 24
        stored.developerVolumeMilliliters = 1_500
        stored.phaseDurationOverrides = [.developer: 111]

        // Simulate a preset saved before a datasheet correction.
        let staleDeveloper = Chemical(
            id: stored.developer.id,
            manufacturer: stored.developer.manufacturer,
            name: "OUTDATED",
            role: .developer,
            dilutions: [ChemicalDilution(ratio: stored.developerDilution.ratio)]
        )
        stored.developer = staleDeveloper

        let refreshed = DarkroomCatalog.refreshed(stored)

        XCTAssertEqual(refreshed.developer.name, DarkroomCatalog.chemical(id: staleDeveloper.id)?.name)
        XCTAssertEqual(refreshed.developerDilution.ratio, stored.developerDilution.ratio)
        XCTAssertEqual(refreshed.paperSize.id, customSize.id)
        XCTAssertEqual(refreshed.developerTemperatureCelsius, 24)
        XCTAssertEqual(refreshed.developerVolumeMilliliters, 1_500)
        XCTAssertEqual(refreshed.phaseDurationOverrides[.developer], 111)
    }

    /// Datasheet: MULTIGRADE RC Cooltone doubles the development time, and the same
    /// sheet halves the capacity for it.
    func testCooltoneUsesDoubledTimeAndHalvedCapacity() throws {
        let developer = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-multigrade"))
        let dilution = try XCTUnwrap(developer.dilutions.first { $0.ratio == "1+9" })
        let cooltone = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-rc-cooltone"))
        let deluxe = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-rc-deluxe"))

        let cooltoneTime = dilution.timeRange(
            for: cooltone,
            temperatureCelsius: 20,
            chemical: developer
        )
        let deluxeTime = dilution.timeRange(
            for: deluxe,
            temperatureCelsius: 20,
            chemical: developer
        )

        XCTAssertEqual(cooltoneTime.recommended, deluxeTime.recommended * 2)
        XCTAssertTrue(
            dilution.isDocumented(
                for: cooltone,
                temperatureCelsius: 20,
                chemical: developer
            )
        )

        let cooltoneUsage = ChemicalUsageEntry(
            paperType: .resinCoated,
            areaSquareMeters: 1,
            paperID: cooltone.id
        )
        let deluxeUsage = ChemicalUsageEntry(
            paperType: .resinCoated,
            areaSquareMeters: 1,
            paperID: deluxe.id
        )

        let cooltoneRemaining = dilution.capacityPercent(usages: [cooltoneUsage], workingSolutionLiters: 1)
        let deluxeRemaining = dilution.capacityPercent(usages: [deluxeUsage], workingSolutionLiters: 1)

        XCTAssertNotNil(cooltoneRemaining)
        XCTAssertNotNil(deluxeRemaining)
        XCTAssertLessThan(try XCTUnwrap(cooltoneRemaining), try XCTUnwrap(deluxeRemaining))
    }

    /// Adofix Plus 1+9 borrows the one printed minute, so it must never claim the
    /// datasheet seal even though it is still offered and still returns a usable time.
    func testEstimatedRuleIsUsableButNotDocumented() throws {
        let fixer = try XCTUnwrap(DarkroomCatalog.chemical(id: "adox-adofix-plus"))
        let dilution = try XCTUnwrap(fixer.dilutions.first { $0.ratio == "1+9" })
        let paper = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomabrom"))

        XCTAssertTrue(dilution.isApplicable(for: paper, chemical: fixer))
        XCTAssertFalse(dilution.isDocumented(for: paper, chemical: fixer))
        XCTAssertEqual(
            dilution.timeRange(
                for: paper,
                temperatureCelsius: 20,
                chemical: fixer
            ).recommended,
            60
        )
        XCTAssertTrue(fixer.isApplicable(for: paper))
    }

    /// Fomaspeed PAN datasheet (FOMA 10/26): Fomatol LQN 1+7 60–90 s, Fomacitro 1+19
    /// 10–20 s, Fomafix 1+5 90 s or Fomafix P 3 min, wash 2 min above 12 °C, else 4 min.
    func testFomaspeedPanMatchesDatasheet() throws {
        let paper = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomaspeed-pan"))
        XCTAssertEqual(paper.type, .resinCoated)
        XCTAssertEqual(paper.availableSizes.count, 4)
        XCTAssertEqual(paper.washDuration(for: 15), 120)
        XCTAssertEqual(paper.washDuration(for: 10), 240)

        let expected: [(id: String, ratio: String, minimum: TimeInterval, maximum: TimeInterval)] = [
            ("foma-fomatol-lqn", "1+7", 60, 90),
            ("foma-fomacitro", "1+19", 10, 20),
            ("foma-fomafix", "1+5", 90, 90),
            ("foma-fomafix-p", "working solution", 180, 180)
        ]

        for entry in expected {
            let chemical = try XCTUnwrap(DarkroomCatalog.chemical(id: entry.id))
            let dilution = try XCTUnwrap(chemical.dilutions.first { $0.ratio == entry.ratio })
            let time = dilution.timeRange(for: paper, temperatureCelsius: 20, chemical: chemical)

            XCTAssertEqual(time.minimum, entry.minimum, entry.id)
            XCTAssertEqual(time.maximum, entry.maximum, entry.id)
            XCTAssertTrue(
                dilution.isDocumented(for: paper, temperatureCelsius: 20, chemical: chemical),
                entry.id
            )
        }
    }

    /// KODAK E103CP: Indicator Stop Bath 1:63, 10 s for RC and 15 s for fiber-base
    /// papers – for a paper of any brand, because a stop bath does not follow the brand.
    func testKodakIndicatorStopBathMatchesDatasheet() throws {
        let stopBath = try XCTUnwrap(DarkroomCatalog.chemical(id: "kodak-indicator-stop-bath"))
        XCTAssertEqual(stopBath.role, .stopBath)
        XCTAssertEqual(stopBath.dilutions.map(\.ratio), ["1+63"])
        let dilution = try XCTUnwrap(stopBath.dilutions.first)

        let expected: [(paperID: String, seconds: TimeInterval)] = [
            ("foma-fomaspeed-variant", 10),
            ("ilford-multigrade-rc-deluxe", 10),
            ("foma-fomabrom-variant", 15),
            ("ilford-multigrade-fb-classic", 15)
        ]

        for entry in expected {
            let paper = try XCTUnwrap(DarkroomCatalog.paper(id: entry.paperID))
            XCTAssertTrue(stopBath.isApplicable(for: paper), entry.paperID)
            XCTAssertTrue(
                dilution.isDocumented(for: paper, temperatureCelsius: 20, chemical: stopBath),
                entry.paperID
            )
            XCTAssertEqual(
                dilution.timeRange(for: paper, temperatureCelsius: 20, chemical: stopBath).recommended,
                entry.seconds,
                entry.paperID
            )
        }
    }

    /// ADOX sheets: Neutol Eco 1+4 is 50 ± 10 s (RC) and 90 ± 10 s (fiber) at 20 °C,
    /// 30 / 70 ± 10 s at 25 °C; MCC Developer 1+6 is 75 / 110 ± 10 s at 20 °C. ADOX has
    /// no paper here, so the times are offered for every paper but never sealed.
    func testAdoxDevelopersUseDatasheetTimesWithoutTheSeal() throws {
        let rcPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomaspeed-variant"))
        let fbPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-fb-classic"))

        let expected: [(id: String, ratio: String, celsius: Double, rc: ClosedRange<TimeInterval>, fb: ClosedRange<TimeInterval>)] = [
            ("adox-neutol-eco", "1+4", 20, 40...60, 80...100),
            ("adox-neutol-eco", "1+4", 25, 20...40, 60...80),
            ("adox-neutol-eco", "1+9", 20, 60...80, 90...110),
            ("adox-neutol-ne", "1+7", 20, 60...60, 90...90),
            ("adox-neutol-ne", "1+15", 25, 60...60, 90...90),
            ("adox-neutol-wa", "1+7", 25, 45...45, 60...60),
            ("adox-mcc-developer", "1+4", 20, 40...60, 80...100),
            ("adox-mcc-developer", "1+6", 20, 65...85, 100...120),
            ("adox-adotol-konstant", "working solution", 20, 120...240, 120...240)
        ]

        for entry in expected {
            let developer = try XCTUnwrap(DarkroomCatalog.chemical(id: entry.id))
            XCTAssertEqual(developer.role, .developer)
            let dilution = try XCTUnwrap(developer.dilutions.first { $0.ratio == entry.ratio })

            for (paper, range) in [(rcPaper, entry.rc), (fbPaper, entry.fb)] {
                let label = "\(entry.id) \(entry.ratio) \(entry.celsius) \(paper.id)"
                let time = dilution.timeRange(for: paper, temperatureCelsius: entry.celsius, chemical: developer)

                XCTAssertEqual(time.minimum, range.lowerBound, label)
                XCTAssertEqual(time.maximum, range.upperBound, label)
                XCTAssertTrue(developer.isApplicable(for: paper), label)
                XCTAssertFalse(developer.isDocumented(for: paper), label)
                XCTAssertFalse(
                    dilution.isDocumented(for: paper, temperatureCelsius: entry.celsius, chemical: developer),
                    label
                )
            }
        }
    }

    /// ADOX states "fixing time for papers: 1 minute" for Adofix Plus without naming a
    /// dilution, so only the strongest one (1+4) may carry the seal.
    func testAdofixPlusSealsOnlyTheStrongestDilution() throws {
        let fixer = try XCTUnwrap(DarkroomCatalog.chemical(id: "adox-adofix-plus"))
        XCTAssertEqual(fixer.role, .fixer)
        let strong = try XCTUnwrap(fixer.dilutions.first { $0.ratio == "1+4" })
        let weak = try XCTUnwrap(fixer.dilutions.first { $0.ratio == "1+9" })

        for paperID in ["foma-fomabrom-variant", "ilford-multigrade-rc-deluxe"] {
            let paper = try XCTUnwrap(DarkroomCatalog.paper(id: paperID))

            XCTAssertEqual(strong.timeRange(for: paper, temperatureCelsius: 20, chemical: fixer).recommended, 60)
            XCTAssertTrue(strong.isDocumented(for: paper, temperatureCelsius: 20, chemical: fixer), paperID)
            XCTAssertEqual(weak.timeRange(for: paper, temperatureCelsius: 20, chemical: fixer).recommended, 60)
            XCTAssertTrue(weak.isApplicable(for: paper, chemical: fixer), paperID)
            XCTAssertFalse(weak.isDocumented(for: paper, temperatureCelsius: 20, chemical: fixer), paperID)
            XCTAssertEqual(fixer.preferredDilution(for: paper).ratio, "1+4", paperID)
        }
    }

    /// The app times tray work only. Fomafix's sheet gives 1+5 for manual and 1+4 for
    /// machine processing, so only 1+5 is in the catalog.
    func testFomafixHasNoMachineDilution() throws {
        let fixer = try XCTUnwrap(DarkroomCatalog.chemical(id: "foma-fomafix"))

        XCTAssertEqual(fixer.dilutions.map(\.ratio), ["1+5"])
    }

    /// Wave 3 (Kodak E103CP, Rollei and Compard sheets by Maco, Amaloco and Moersch
    /// product pages): seconds at 20 °C for an RC and a fiber-base paper; `nil` means the
    /// source gives no time for that base at that dilution.
    func testThirdWaveChemistryMatchesItsSources() throws {
        let rcPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-rc-deluxe"))
        let fbPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomabrom-variant"))

        typealias Seconds = ClosedRange<TimeInterval>
        let expected: [(id: String, role: ChemicalRole, ratio: String, rc: Seconds?, fb: Seconds?)] = [
            ("kodak-dektol", .developer, "1+2", 45...180, 45...240),
            ("kodak-rapid-fixer", .fixer, "1+7", 120...120, 300...600),
            ("kodak-fixer", .fixer, "working solution", 120...120, 300...600),
            ("kodak-kodafix", .fixer, "1+7", 120...120, 300...600),
            ("rollei-rpn-print-neutral", .developer, "1+9", 120...120, 120...120),
            ("rollei-rpn-print-neutral", .developer, "1+6", 120...120, 120...120),
            ("rollei-rpn-print-neutral", .developer, "1+12", 120...180, 120...180),
            ("rollei-rpn-print-neutral", .developer, "1+4", 60...90, 60...90),
            ("rollei-rpn-print-neutral", .developer, "1+2", 30...45, 30...45),
            ("rollei-rcs-citro-stop", .stopBath, "1+19", 60...60, 60...60),
            ("rollei-rxa-fix-acid", .fixer, "1+4", 60...60, 60...60),
            ("rollei-rxa-fix-acid", .fixer, "1+7", 60...120, 60...120),
            ("rollei-rxa-fix-acid", .fixer, "1+9", 120...180, 180...240),
            ("rollei-rxn-fix-neutral", .fixer, "1+4", 60...60, 120...120),
            ("rollei-rxn-fix-neutral", .fixer, "1+7", 60...120, 120...180),
            ("rollei-rxn-fix-neutral", .fixer, "1+9", 120...180, nil),
            ("compard-fix-ag", .fixer, "1+5", 30...60, 60...180),
            ("compard-fix-ag", .fixer, "1+7", 60...90, 180...300),
            ("amaloco-am-6006", .developer, "1+9", 90...90, 90...120),
            ("amaloco-s-10", .stopBath, "1+19", 30...60, 30...60),
            ("amaloco-x-55", .fixer, "1+4", 30...60, nil),
            ("amaloco-x-55", .fixer, "1+7", nil, 240...360),
            ("moersch-se2-warm", .developer, "1+14", 120...120, 120...120),
            ("moersch-se2-warm", .developer, "1+9", 60...75, nil),
            ("moersch-ats-alkaline", .fixer, "1+5", 45...120, 45...120)
        ]

        for entry in expected {
            let chemical = try XCTUnwrap(DarkroomCatalog.chemical(id: entry.id), entry.id)
            XCTAssertEqual(chemical.role, entry.role, entry.id)
            let dilution = try XCTUnwrap(chemical.dilutions.first { $0.ratio == entry.ratio }, entry.id)

            for (paper, range) in [(rcPaper, entry.rc), (fbPaper, entry.fb)] {
                let label = "\(entry.id) \(entry.ratio) \(paper.id)"

                guard let range else {
                    XCTAssertFalse(dilution.isApplicable(for: paper, chemical: chemical), label)
                    continue
                }

                let time = dilution.timeRange(for: paper, temperatureCelsius: 20, chemical: chemical)
                XCTAssertEqual(time.minimum, range.lowerBound, label)
                XCTAssertEqual(time.maximum, range.upperBound, label)
                XCTAssertTrue(chemical.isApplicable(for: paper), label)
                // None of these makers has a paper in the catalog: stop baths and fixers
                // carry the seal on any paper, developers never do.
                XCTAssertEqual(
                    dilution.isDocumented(for: paper, temperatureCelsius: 20, chemical: chemical),
                    entry.role != .developer,
                    label
                )
            }
        }
    }

    /// Chemistry made only for processors stays out of the catalog, and no dilution list
    /// of the third wave grows beyond what its source gives for tray work.
    func testMachineOnlyChemistryIsNotInTheCatalog() throws {
        let names = DarkroomCatalog.chemicals.map { "\($0.manufacturer) \($0.name)".uppercased() }

        XCTAssertFalse(names.contains { $0.contains("POLYMAX RT") })
        XCTAssertFalse(names.contains { $0.contains("2000 RT") })

        let dilutions: [String: [String]] = [
            "kodak-rapid-fixer": ["1+7"],
            "rollei-rpn-print-neutral": ["1+9", "1+6", "1+12", "1+4", "1+2"],
            "amaloco-am-6006": ["1+9"]
        ]
        for (id, ratios) in dilutions {
            let chemical = try XCTUnwrap(DarkroomCatalog.chemical(id: id), id)
            XCTAssertEqual(chemical.dilutions.map(\.ratio), ratios, id)
        }
    }

    /// HARMAN Selenium TDS: 1+3 is visual toning (25× 8×10" / L), 1+20 is 2–4 min
    /// archival protection. The toner is for all RC and FB papers.
    func testHarmanSeleniumMatchesDatasheet() throws {
        let toner = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-harman-selenium"))
        XCTAssertEqual(toner.role, .toner)
        XCTAssertEqual(toner.dilutions.map(\.ratio), ["1+3", "1+20"])

        let normal = try XCTUnwrap(toner.dilutions.first { $0.ratio == "1+3" })
        XCTAssertTrue(normal.timeRules.isEmpty)
        XCTAssertEqual(normal.capacityRules.map(\.squareMetersPerLiter), [1.3, 1.3])

        let archival = try XCTUnwrap(toner.dilutions.first { $0.ratio == "1+20" })
        let ilfordPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-rc-deluxe"))
        let fomaPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomabrom-variant"))
        XCTAssertEqual(
            archival.timeRange(
                for: ilfordPaper,
                temperatureCelsius: 20,
                chemical: toner
            ),
            TimeRange(minimum: 120, maximum: 240)
        )
        XCTAssertEqual(
            archival.postToningWashDuration(for: ilfordPaper, waterTemperatureCelsius: 20),
            2 * 60
        )
        XCTAssertEqual(
            archival.postToningWashDuration(for: fomaPaper, waterTemperatureCelsius: 20),
            30 * 60
        )
        XCTAssertTrue(toner.isApplicable(for: ilfordPaper))
        XCTAssertTrue(toner.isApplicable(for: fomaPaper))
    }

    func testFomatonerSepiaUsesDatasheetBleachTime() throws {
        let toner = try XCTUnwrap(DarkroomCatalog.chemical(id: "foma-fomatoner-sepia"))
        let paper = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomabrom-variant"))
        let dilution = try XCTUnwrap(toner.dilutions.first)

        XCTAssertEqual(
            dilution.timeRange(
                for: paper,
                temperatureCelsius: 25,
                chemical: toner
            ),
            TimeRange(minimum: 120, maximum: 180)
        )
        XCTAssertTrue(
            dilution.isDocumented(
                for: paper,
                temperatureCelsius: 25,
                chemical: toner
            )
        )
        XCTAssertNil(dilution.postToningWashDuration(for: paper, waterTemperatureCelsius: 20))
    }
}
