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

    /// Foma prints no sizes in its paper sheets. Besides the metric range, its papers
    /// carry the inch cuts Foma sells (8x10, 11x14 and 12x16 in); Fomaspeed PAN and
    /// Fomapastel MG keep the lists printed for them.
    func testFomaPapersOfferTheInchCutsNextToTheMetricRange() throws {
        let eightByTen = "2030x2540", elevenByFourteen = "2790x3560", twelveBySixteen = "3050x4060"
        let unchanged = ["foma-fomaspeed-pan": 4, "foma-fomapastel-mg": 3]

        for paper in DarkroomCatalog.papers where paper.manufacturer == "Foma" {
            let ids = paper.availableSizes.map(\.id)

            if let count = unchanged[paper.id] {
                XCTAssertEqual(ids.count, count, paper.id)
                continue
            }

            for id in [eightByTen, elevenByFourteen, twelveBySixteen] {
                XCTAssertTrue(ids.contains(id), "\(paper.id) is missing \(id)")
            }
            XCTAssertEqual(ids.count, paper.id == "foma-retrobrom-sp" ? 9 : 11, paper.id)

            // Smallest first, so the picker reads in order and the default is the smallest.
            let areas = paper.availableSizes.map(\.areaSquareMeters)
            XCTAssertEqual(areas, areas.sorted(), paper.id)
        }
    }

    /// ILFORD "Product Availability List" (March 2024): every paper has its own range of
    /// stock sheet sizes. Metric cuts are 17.8x24 and 24x30.5 cm, not 18x24 and 24x30.
    func testIlfordSheetSizesFollowTheAvailabilityList() throws {
        for paper in DarkroomCatalog.papers {
            let identifiers = paper.availableSizes.map(\.id)
            XCTAssertEqual(identifiers.count, Set(identifiers).count, paper.id)
        }

        // Identifiers are tenths of a millimetre, so the check does not depend on the
        // locale's decimal separator: 5x7 in = 1270x1778, 17.8x24 cm = 1780x2400 …
        func sizes(_ paperID: String) throws -> [String] {
            try XCTUnwrap(DarkroomCatalog.paper(id: paperID)).availableSizes.map(\.id)
        }
        let fourByFive = "1016x1270", fiveBySeven = "1270x1778", eightByTen = "2032x2540"
        let elevenByFourteen = "2794x3556", twelveBySixteen = "3048x4064"
        let sixteenByTwenty = "4064x5080", twentyByTwentyFour = "5080x6096"
        let metricSmall = "1780x2400", metricLarge = "2400x3050", a4 = "2100x2970"

        XCTAssertEqual(
            try sizes("ilford-harman-direct-positive-fb"),
            [fourByFive, fiveBySeven, eightByTen, elevenByFourteen, sixteenByTwenty]
        )
        XCTAssertEqual(
            try sizes("ilford-multigrade-rc-cooltone"),
            [fiveBySeven, eightByTen, metricLarge, elevenByFourteen, twelveBySixteen]
        )
        let fiberBase = [
            fiveBySeven, metricSmall, eightByTen, metricLarge,
            elevenByFourteen, twelveBySixteen, sixteenByTwenty, twentyByTwentyFour
        ]
        for paperID in [
            "ilford-multigrade-fb-classic", "ilford-multigrade-fb-cooltone",
            "ilford-multigrade-fb-warmtone", "ilford-multigrade-art-300"
        ] {
            XCTAssertEqual(try sizes(paperID), fiberBase, paperID)
        }
        XCTAssertEqual(
            try sizes("kentmere-vc-select"),
            [fiveBySeven, metricSmall, eightByTen, a4, metricLarge, elevenByFourteen]
        )
        XCTAssertEqual(try sizes("ilford-multigrade-rc-deluxe").count, 18)
        XCTAssertTrue(try sizes("ilford-multigrade-rc-deluxe").contains(twentyByTwentyFour))
        XCTAssertFalse(try sizes("ilford-multigrade-rc-portfolio").contains(twentyByTwentyFour))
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

    /// The current sheet (MULTIGRADE RC PAPERS, Oct 2020) processes every RC paper the
    /// same way, so MULTIGRADE RC Cooltone starts from the normal time. Its own June
    /// 2010 sheet prints a longer time for the coolest tone – the upper end of the
    /// range: MULTIGRADE 1+9 2:00, 1+14 3:00, PQ UNIVERSAL 3:00, BROMOPHEN 3:00–4:00 –
    /// and the developers sheet halves the capacity for that case.
    func testCooltoneStartsFromTheNormalTimeAndAllowsTheCoolestToneTime() throws {
        let cooltone = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-rc-cooltone"))
        let deluxe = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-rc-deluxe"))

        let baths: [(id: String, ratio: String, coolest: TimeInterval)] = [
            ("ilford-multigrade", "1+9", 120),
            ("ilford-multigrade", "1+14", 180),
            ("ilford-pq-universal", "1+9", 180),
            ("ilford-bromophen", "1+3", 240)
        ]
        for bath in baths {
            let chemical = try XCTUnwrap(DarkroomCatalog.chemical(id: bath.id))
            let bathDilution = try XCTUnwrap(chemical.dilutions.first { $0.ratio == bath.ratio })
            let label = "\(bath.id) \(bath.ratio)"
            let normal = bathDilution.timeRange(for: deluxe, temperatureCelsius: 20, chemical: chemical)
            let cool = bathDilution.timeRange(for: cooltone, temperatureCelsius: 20, chemical: chemical)

            XCTAssertEqual(cool.recommended, normal.recommended, label)
            XCTAssertEqual(cool.minimum, normal.recommended, label)
            XCTAssertEqual(cool.maximum, bath.coolest, label)
            XCTAssertTrue(
                bathDilution.isDocumented(for: cooltone, temperatureCelsius: 20, chemical: chemical),
                label
            )
        }

        let developer = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-multigrade"))
        let dilution = try XCTUnwrap(developer.dilutions.first { $0.ratio == "1+9" })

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

    /// No ADOX page prints a time for Adofix Plus 1+9, so it must never claim the
    /// datasheet seal even though it is still offered and still returns a usable time
    /// (for fiber-base paper the 2 minutes the German page gives for 1+7).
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
            120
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
    /// 30 / 70 ± 10 s at 25 °C; MCC Developer 1+6 is 75 / 110 ± 10 s at 20 °C; Neutol
    /// NE and WA are 60 / 90 ± 10 s at 1+7 and 90 / 120 ± 10 s at the economy dilution
    /// 1+11 (20 °C), with rows for 25 and 30 °C. ADOX has
    /// no paper here, so the times are offered for every paper but never sealed.
    func testAdoxDevelopersUseDatasheetTimesWithoutTheSeal() throws {
        let rcPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomaspeed-variant"))
        let fbPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-fb-classic"))

        let expected: [(id: String, ratio: String, celsius: Double, rc: ClosedRange<TimeInterval>, fb: ClosedRange<TimeInterval>)] = [
            ("adox-neutol-eco", "1+4", 20, 40...60, 80...100),
            ("adox-neutol-eco", "1+4", 25, 20...40, 60...80),
            ("adox-neutol-eco", "1+9", 20, 60...80, 90...110),
            ("adox-neutol-ne", "1+7", 20, 50...70, 80...100),
            ("adox-neutol-ne", "1+11", 20, 80...100, 110...130),
            ("adox-neutol-ne", "1+11", 25, 50...70, 80...100),
            ("adox-neutol-ne", "1+7", 30, 20...40, 35...55),
            ("adox-neutol-wa", "1+7", 25, 35...55, 50...70),
            ("adox-neutol-wa", "1+11", 30, 35...55, 50...70),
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

    /// ADOX's German page prints Adofix Plus paper times for 1+4 (PE 30 s, baryta
    /// 60 s) and 1+7 (PE 50 s; the 120 s line for baryta is mislabelled, so it is an
    /// estimate). 1+9 has no printed time: 1 min for RC and 2 min for fiber-base
    /// paper, never sealed.
    func testAdofixPlusSealsOnlyThePrintedTimes() throws {
        let fixer = try XCTUnwrap(DarkroomCatalog.chemical(id: "adox-adofix-plus"))
        XCTAssertEqual(fixer.role, .fixer)
        XCTAssertEqual(fixer.dilutions.map(\.ratio), ["1+4", "1+7", "1+9"])

        let middle = try XCTUnwrap(fixer.dilutions.first { $0.ratio == "1+7" })
        let rcPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-rc-deluxe"))
        let fbPaper = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomabrom-variant"))
        XCTAssertEqual(middle.timeRange(for: rcPaper, temperatureCelsius: 20, chemical: fixer).recommended, 50)
        XCTAssertTrue(middle.isDocumented(for: rcPaper, temperatureCelsius: 20, chemical: fixer))
        XCTAssertEqual(middle.timeRange(for: fbPaper, temperatureCelsius: 20, chemical: fixer).recommended, 120)
        XCTAssertTrue(middle.isApplicable(for: fbPaper, chemical: fixer))
        XCTAssertFalse(middle.isDocumented(for: fbPaper, temperatureCelsius: 20, chemical: fixer))
        XCTAssertTrue(middle.capacityRules.isEmpty)

        let strong = try XCTUnwrap(fixer.dilutions.first { $0.ratio == "1+4" })
        let weak = try XCTUnwrap(fixer.dilutions.first { $0.ratio == "1+9" })

        let expected: [(paperID: String, strong: TimeInterval, weak: TimeInterval)] = [
            ("foma-fomabrom-variant", 60, 120),
            ("ilford-multigrade-rc-deluxe", 30, 60)
        ]
        for (paperID, strongSeconds, weakSeconds) in expected {
            let paper = try XCTUnwrap(DarkroomCatalog.paper(id: paperID))

            XCTAssertEqual(
                strong.timeRange(for: paper, temperatureCelsius: 20, chemical: fixer).recommended,
                strongSeconds,
                paperID
            )
            XCTAssertTrue(strong.isDocumented(for: paper, temperatureCelsius: 20, chemical: fixer), paperID)
            XCTAssertEqual(
                weak.timeRange(for: paper, temperatureCelsius: 20, chemical: fixer).recommended,
                weakSeconds,
                paperID
            )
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
            ("moersch-se2-warm", .developer, "1+9", 60...75, 60...75),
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

    /// Wash aids are for fiber-base paper only: every rule is a fiber-base rule, the
    /// bath time has the seal on any brand, and resin-coated paper is not offered one.
    func testWashAidsAreFiberBaseOnlyAndMatchTheirSources() throws {
        XCTAssertEqual(
            Set(DarkroomCatalog.washAids.map(\.id)),
            ["ilford-washaid", "kodak-hypo-clearing-agent", "adox-thio-clear-eco", "moersch-hca"]
        )
        XCTAssertEqual(ChemicalRole.washAid.phase, .washAid)
        XCTAssertFalse(ChemicalRole.required.contains(.washAid))

        let expected: [(id: String, ratio: String, seconds: TimeInterval)] = [
            ("ilford-washaid", "1+4", 600),
            ("kodak-hypo-clearing-agent", "1+4", 180),
            ("adox-thio-clear-eco", "1+19", 120),
            ("moersch-hca", "1+9", 180),
            ("moersch-hca", "1+19", 300)
        ]
        XCTAssertEqual(DarkroomCatalog.washAids.flatMap(\.dilutions).count, expected.count)

        for entry in expected {
            let washAid = try XCTUnwrap(DarkroomCatalog.chemical(id: entry.id))
            let dilution = try XCTUnwrap(washAid.dilutions.first { $0.ratio == entry.ratio })
            XCTAssertTrue(dilution.timeRules.allSatisfy { $0.paperType == .fiberBased && $0.paperID == nil })
            XCTAssertTrue(dilution.capacityRules.allSatisfy { $0.paperType == .fiberBased })

            for paper in DarkroomCatalog.papers {
                let label = "\(entry.id) \(entry.ratio) \(paper.id)"
                let temperature = DevelopmentSession.washAidTemperatureCelsius

                guard paper.type == .fiberBased else {
                    XCTAssertFalse(dilution.isApplicable(for: paper, chemical: washAid), label)
                    XCTAssertFalse(washAid.isApplicable(for: paper), label)
                    continue
                }

                XCTAssertEqual(
                    dilution.timeRange(for: paper, temperatureCelsius: temperature, chemical: washAid).recommended,
                    entry.seconds,
                    label
                )
                XCTAssertTrue(washAid.isApplicable(for: paper), label)
                XCTAssertTrue(
                    dilution.isDocumented(for: paper, temperatureCelsius: temperature, chemical: washAid),
                    label
                )
                // Whatever the maker says, the wash is never longer than the paper's own.
                for water in [8.0, 15, 20, 24] {
                    XCTAssertLessThanOrEqual(
                        dilution.washDurationAfterWashAid(
                            for: paper,
                            waterTemperatureCelsius: water,
                            chemical: washAid
                        ),
                        paper.washDuration(for: water),
                        label
                    )
                }
            }
        }

        // Kodak E-103CP: 21 sheets 8x10 in per litre without a pre-rinse.
        let kodak = try XCTUnwrap(DarkroomCatalog.chemical(id: "kodak-hypo-clearing-agent"))
        XCTAssertEqual(
            try XCTUnwrap(kodak.dilutions.first?.capacityRules.first).squareMetersPerLiter,
            21 * 0.2032 * 0.254,
            accuracy: 0.01
        )
        // Only ILFORD asks for a timed wash before the bath.
        XCTAssertEqual(
            DarkroomCatalog.washAids.filter { $0.dilutions.contains { $0.washAid?.rinseBefore != nil } }.map(\.id),
            ["ilford-washaid"]
        )
    }

    /// No other kind of chemistry carries a wash-aid procedure.
    func testOnlyWashAidsCarryAWashAidProcedure() {
        for chemical in DarkroomCatalog.chemicals where chemical.role != .washAid {
            XCTAssertTrue(chemical.dilutions.allSatisfy { $0.washAid == nil }, chemical.id)
        }
    }

    /// Stabilisers (maker pages): ADOX Adostab 1+20 to 1+40 for 120 s, Moersch Lobostab
    /// 1+19 for one minute, 2 m² per litre (Adostab 1+40: 1 m², the same 40 m² per
    /// bottle in twice the volume). They protect the finished silver image,
    /// so the time and the seal hold for every paper, RC or fiber-base, of any brand.
    func testStabilizersMatchTheirSourcesForEveryPaper() throws {
        XCTAssertEqual(Set(DarkroomCatalog.stabilizers.map(\.id)), ["adox-adostab", "moersch-lobostab"])
        XCTAssertEqual(ChemicalRole.stabilizer.phase, .stabilizing)
        XCTAssertFalse(ChemicalRole.required.contains(.stabilizer))

        let expected: [(id: String, ratio: String, seconds: TimeInterval, squareMeters: Double)] = [
            ("adox-adostab", "1+20", 120, 2.0),
            ("adox-adostab", "1+40", 120, 1.0),
            ("moersch-lobostab", "1+19", 60, 2.0)
        ]

        for entry in expected {
            let stabilizer = try XCTUnwrap(DarkroomCatalog.chemical(id: entry.id))
            XCTAssertEqual(stabilizer.role, .stabilizer)
            let dilution = try XCTUnwrap(stabilizer.dilutions.first { $0.ratio == entry.ratio })

            for paper in DarkroomCatalog.papers {
                let label = "\(entry.id) \(entry.ratio) \(paper.id)"
                let time = dilution.timeRange(
                    for: paper,
                    temperatureCelsius: DevelopmentSession.stabilizerTemperatureCelsius,
                    chemical: stabilizer
                )

                XCTAssertEqual(time.recommended, entry.seconds, label)
                XCTAssertTrue(stabilizer.isApplicable(for: paper), label)
                XCTAssertTrue(
                    dilution.isDocumented(
                        for: paper,
                        temperatureCelsius: DevelopmentSession.stabilizerTemperatureCelsius,
                        chemical: stabilizer
                    ),
                    label
                )
            }

            XCTAssertEqual(
                Set(dilution.capacityRules.map(\.squareMetersPerLiter)),
                [entry.squareMeters],
                "\(entry.id) \(entry.ratio)"
            )
        }
    }

    /// ILFORD ILFOTOL (Sundry chemicals sheet, Dec 2017; MULTIGRADE RC papers, Oct 2020;
    /// MULTIGRADE FB WARMTONE, Jul 2018): final rinse 1+200 for RC and fiber-base
    /// prints, "a few seconds, the time is not critical". No figure is printed, so the
    /// catalog holds no time at all; the rinse is still offered for every paper, and
    /// there is no capacity to count down.
    func testWettingAgentMatchesTheIlfotolSheetWithoutClaimingAPrintedTime() throws {
        XCTAssertEqual(DarkroomCatalog.wettingAgents.map(\.id), ["ilford-ilfotol"])
        XCTAssertEqual(ChemicalRole.wettingAgent.phase, .wettingAgent)
        XCTAssertFalse(ChemicalRole.required.contains(.wettingAgent))

        let ilfotol = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-ilfotol"))
        XCTAssertEqual(ilfotol.role, .wettingAgent)
        XCTAssertEqual(ilfotol.dilutions.map(\.ratio), ["1+200"])
        let dilution = try XCTUnwrap(ilfotol.dilutions.first)
        XCTAssertTrue(dilution.capacityRules.isEmpty)
        XCTAssertTrue(dilution.timeRules.isEmpty)

        // 5 ml of concentrate per litre of rinse water, as the sheet puts it.
        XCTAssertEqual(dilution.mixComponents(totalMilliliters: 1_000).chemicalMilliliters, 5)
        XCTAssertNil(dilution.capacityPercent(usages: [], workingSolutionLiters: 1))

        for paper in DarkroomCatalog.papers {
            XCTAssertTrue(ilfotol.isApplicable(for: paper), paper.id)
            XCTAssertEqual(ilfotol.preferredDilution(for: paper), dilution, paper.id)
        }
    }

    /// A stabiliser must never turn up among the baths a session cannot start without.
    func testDefaultSessionHasNoStabilizerAmongRequiredBaths() {
        let session = DarkroomCatalog.defaultSession

        for chemical in [session.developer, session.stopBath, session.fixer] {
            XCTAssertNotEqual(chemical.role, .stabilizer)
        }
        XCTAssertNil(session.stabilizer)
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

    private func capacities(_ chemicalID: String, _ ratio: String) throws -> [PaperType: Double] {
        let chemical = try XCTUnwrap(DarkroomCatalog.chemical(id: chemicalID))
        let dilution = try XCTUnwrap(chemical.dilutions.first { $0.ratio == ratio })
        return Dictionary(
            uniqueKeysWithValues: dilution.capacityRules.map { ($0.paperType, $0.squareMetersPerLiter) }
        )
    }

    /// Foma prints developer and toner capacities per package, not per litre:
    /// Fomatol P 3.75 / 7.5 m² per 2.5 L, Fomatol PW 1.5 m² per package (1 L of
    /// undiluted solution) and only for Fomatone MG Classic and Retrobrom Sp,
    /// Fomatoner Sepia 5 m² per 2.5 L of each bath. GD-L has a capacity for 1+2 only.
    func testFomaCapacitiesArePerLitreOfWorkingSolution() throws {
        XCTAssertEqual(try capacities("foma-fomatol-p", "stock"), [.fiberBased: 1.5, .resinCoated: 3.0])
        let fomatolPW = try XCTUnwrap(DarkroomCatalog.chemical(id: "foma-fomatol-pw"))
        for (ratio, squareMeters) in [("1+0", 1.5), ("1+1", 0.75), ("1+3", 0.375)] {
            let dilution = try XCTUnwrap(fomatolPW.dilutions.first { $0.ratio == ratio })
            XCTAssertEqual(
                Set(dilution.capacityRules.map(\.paperID)),
                ["foma-fomatone-mg-classic", "foma-retrobrom-sp"],
                ratio
            )
            XCTAssertTrue(dilution.capacityRules.allSatisfy { $0.squareMetersPerLiter == squareMeters }, ratio)
        }
        // Fomabrom has a Fomatol PW time but no printed capacity: its use is not counted.
        let undiluted = try XCTUnwrap(fomatolPW.dilutions.first { $0.ratio == "1+0" })
        let fomabromUse = ChemicalUsageEntry(paperType: .fiberBased, areaSquareMeters: 1, paperID: "foma-fomabrom")
        let fomatoneUse = ChemicalUsageEntry(
            paperType: .fiberBased,
            areaSquareMeters: 0.75,
            paperID: "foma-fomatone-mg-classic"
        )
        XCTAssertEqual(undiluted.capacityPercent(usages: [fomabromUse], workingSolutionLiters: 1), 100)
        XCTAssertEqual(undiluted.capacityPercent(usages: [fomatoneUse], workingSolutionLiters: 1), 50)
        XCTAssertEqual(try capacities("foma-fomatoner-sepia", "1+9"), [.fiberBased: 2.0, .resinCoated: 2.0])
        XCTAssertEqual(try capacities("foma-gd-l", "1+2"), [.fiberBased: 2.5, .resinCoated: 5.0])
        XCTAssertEqual(try capacities("foma-gd-l", "1+3"), [:])
    }

    /// HARMAN Warmtone developer sheet: RC 1½–3 min, FB 2½–5 min, 60 RC or 35 FB
    /// sheets 8x10 in per litre of 1+9. MULTIGRADE FB WARMTONE keeps the shorter time
    /// its own sheet prints.
    func testHarmanWarmtoneDeveloperMatchesDatasheet() throws {
        let developer = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-harman-warmtone"))
        let dilution = try XCTUnwrap(developer.dilutions.first)
        XCTAssertEqual(developer.dilutions.map(\.ratio), ["1+9"])

        let expected: [(paperID: String, range: TimeRange, documented: Bool)] = [
            ("ilford-multigrade-rc-deluxe", TimeRange(minimum: 90, maximum: 180, recommended: 120), true),
            ("ilford-multigrade-rc-warmtone", TimeRange(minimum: 90, maximum: 180, recommended: 120), true),
            ("ilford-multigrade-rc-cooltone", TimeRange(minimum: 180, maximum: 360), false),
            ("ilford-multigrade-fb-classic", TimeRange(minimum: 150, maximum: 300, recommended: 180), true),
            ("ilford-harman-direct-positive-fb", TimeRange(minimum: 150, maximum: 300, recommended: 180), true),
            ("ilford-multigrade-fb-warmtone", TimeRange(minimum: 90, maximum: 180), true)
        ]
        for entry in expected {
            let paper = try XCTUnwrap(DarkroomCatalog.paper(id: entry.paperID), entry.paperID)
            XCTAssertTrue(dilution.isApplicable(for: paper, chemical: developer), entry.paperID)
            XCTAssertEqual(
                dilution.timeRange(for: paper, temperatureCelsius: 20, chemical: developer),
                entry.range,
                entry.paperID
            )
            XCTAssertEqual(
                dilution.isDocumented(for: paper, temperatureCelsius: 20, chemical: developer),
                entry.documented,
                entry.paperID
            )
        }

        // The sheet prints a recommended time next to each range: RC 2 min, FB 3 min.
        let resin = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-rc-deluxe"))
        let fiber = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-fb-classic"))
        XCTAssertEqual(dilution.timeRange(for: resin, temperatureCelsius: 20, chemical: developer).recommended, 120)
        XCTAssertEqual(dilution.timeRange(for: fiber, temperatureCelsius: 20, chemical: developer).recommended, 180)

        let capacity = try capacities("ilford-harman-warmtone", "1+9")
        // The sheet prints the areas itself: 30 m² (RC) and 18 m² (FB) per 10 L.
        XCTAssertEqual(capacity, [.resinCoated: 3.0, .fiberBased: 1.8])
    }

    /// Kentmere Paper Photochemicals (June 2026) prints the 1+4 fixing times, so they
    /// carry the seal. No ILFORD sheet gives ILFOFIX II a paper capacity.
    func testKentmereFixerTimesAreDocumentedAndIlfofixHasNoCapacity() throws {
        let fixer = try XCTUnwrap(DarkroomCatalog.chemical(id: "kentmere-fixer"))
        let strong = try XCTUnwrap(fixer.dilutions.first { $0.ratio == "1+4" })
        XCTAssertFalse(strong.timeRules.contains { $0.isEstimated })

        let resin = try XCTUnwrap(DarkroomCatalog.paper(id: "kentmere-vc-select"))
        let fiber = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-fb-classic"))
        XCTAssertEqual(strong.timeRange(for: resin, temperatureCelsius: 20, chemical: fixer).recommended, 90)
        XCTAssertEqual(strong.timeRange(for: fiber, temperatureCelsius: 20, chemical: fixer).recommended, 180)
        XCTAssertTrue(strong.isDocumented(for: resin, temperatureCelsius: 20, chemical: fixer))
        XCTAssertTrue(strong.isDocumented(for: fiber, temperatureCelsius: 20, chemical: fixer))

        XCTAssertEqual(try capacities("ilford-ilfofix-ii", "stock"), [:])
    }

    /// ILFORD WASHAID: 40 FB sheets 8x10 in per litre = 2.1 m² (the sheet's "2m2" is
    /// the film row); final wash 20 min, or 5 min only in the optimum permanence
    /// sequence after RAPID FIXER / HYPAM 1+4.
    func testIlfordWashaidCapacityAndWashMatchDatasheet() throws {
        XCTAssertEqual(try capacities("ilford-washaid", "1+4"), [.fiberBased: 2.1])

        let washAid = try XCTUnwrap(DarkroomCatalog.chemical(id: "ilford-washaid"))
        let procedure = try XCTUnwrap(washAid.dilutions.first?.washAid)
        XCTAssertEqual(procedure.rinseBefore, 5 * 60)
        XCTAssertEqual(procedure.washAfter, 20 * 60)
        XCTAssertEqual(procedure.shortWashAfter, 5 * 60)
        XCTAssertEqual(
            procedure.shortWashFixers,
            [
                WashAidFixerCondition(fixerID: "ilford-rapid-fixer", ratio: "1+4"),
                WashAidFixerCondition(fixerID: "ilford-hypam", ratio: "1+4")
            ]
        )
        for condition in procedure.shortWashFixers ?? [] {
            let fixer = try XCTUnwrap(DarkroomCatalog.chemical(id: condition.fixerID))
            XCTAssertTrue(fixer.dilutions.contains { $0.ratio == condition.ratio }, condition.fixerID)
        }
    }

    /// Fomatoner Sepia (FOMA 04/25) is a two-bath toner: bleach A 2–3 min at 25 °C, an
    /// intensive wash (RC 3 min, baryta 20–30 min), then toning bath B by eye.
    func testFomatonerSepiaIsATwoBathToner() throws {
        let toner = try XCTUnwrap(DarkroomCatalog.chemical(id: "foma-fomatoner-sepia"))
        let fiber = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomabrom-variant"))
        let resin = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomaspeed-variant"))
        let dilution = try XCTUnwrap(toner.dilutions.first)
        let bleachBath = try XCTUnwrap(dilution.bleachBath)

        // Bath B has no printed time.
        XCTAssertTrue(dilution.timeRules.isEmpty)
        for paper in [fiber, resin] {
            XCTAssertEqual(
                bleachBath.timeRange(for: paper, temperatureCelsius: 25, chemical: toner),
                TimeRange(minimum: 120, maximum: 180),
                paper.id
            )
            XCTAssertTrue(bleachBath.isDocumented(for: paper, temperatureCelsius: 25, chemical: toner), paper.id)
            XCTAssertTrue(dilution.isDocumented(for: paper, chemical: toner), paper.id)
            XCTAssertTrue(dilution.isApplicable(for: paper, chemical: toner), paper.id)
            XCTAssertEqual(dilution.availableTemperatures(for: paper, chemical: toner), [25], paper.id)
            XCTAssertNil(dilution.postToningWashDuration(for: paper, waterTemperatureCelsius: 20), paper.id)
        }
        XCTAssertEqual(dilution.bleachWashRange(for: resin), TimeRange(seconds: 180))
        XCTAssertEqual(dilution.bleachWashRange(for: fiber), TimeRange(minimum: 1_200, maximum: 1_800))
        XCTAssertTrue(toner.isApplicable(for: fiber))

        // No other toner bleaches first.
        for other in DarkroomCatalog.chemicals where other.id != toner.id {
            XCTAssertTrue(other.dilutions.allSatisfy { $0.bleach == nil }, other.id)
        }
    }

    /// Fomatone MG Classic sheet (FOMA 04/25, CZ and EN): Fomatol LQN 1–3 min,
    /// Fomafix 1+5 1.5 min, Fomafix P 3 min – shorter than Foma's other baryta papers.
    func testFomatoneMgClassicFollowsItsOwnSheet() throws {
        let fomatone = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomatone-mg-classic"))
        let fomabrom = try XCTUnwrap(DarkroomCatalog.paper(id: "foma-fomabrom"))

        let developer = try XCTUnwrap(DarkroomCatalog.chemical(id: "foma-fomatol-lqn"))
        let lqn = try XCTUnwrap(developer.dilutions.first { $0.ratio == "1+7" })
        XCTAssertEqual(
            lqn.timeRange(for: fomatone, temperatureCelsius: 20, chemical: developer),
            TimeRange(minimum: 60, maximum: 180)
        )

        let expected: [(id: String, fomatone: TimeInterval, fomabrom: TimeInterval)] = [
            ("foma-fomafix", 90, 180),
            ("foma-fomafix-p", 180, 300)
        ]
        for entry in expected {
            let fixer = try XCTUnwrap(DarkroomCatalog.chemical(id: entry.id))
            let dilution = try XCTUnwrap(fixer.dilutions.first)
            XCTAssertEqual(
                dilution.timeRange(for: fomatone, temperatureCelsius: 20, chemical: fixer).recommended,
                entry.fomatone,
                entry.id
            )
            XCTAssertTrue(dilution.isDocumented(for: fomatone, temperatureCelsius: 20, chemical: fixer), entry.id)
            XCTAssertEqual(
                dilution.timeRange(for: fomabrom, temperatureCelsius: 20, chemical: fixer).recommended,
                entry.fomabrom,
                entry.id
            )
        }
    }

    /// ILFORD prints a recommended time next to the range for fiber-base paper
    /// ("2 min, range 1½–3"); that time is the default, not the middle of the range.
    func testIlfordFiberTimesStartFromTheRecommendedTime() throws {
        let classic = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-multigrade-fb-classic"))
        let directPositive = try XCTUnwrap(DarkroomCatalog.paper(id: "ilford-harman-direct-positive-fb"))

        let expected: [(id: String, ratio: String, range: ClosedRange<TimeInterval>, seconds: TimeInterval)] = [
            ("ilford-multigrade", "1+9", 90...180, 120),
            ("ilford-multigrade", "1+14", 120...300, 180),
            ("ilford-pq-universal", "1+9", 90...180, 120),
            ("ilford-bromophen", "1+3", 90...180, 120)
        ]
        for entry in expected {
            let developer = try XCTUnwrap(DarkroomCatalog.chemical(id: entry.id))
            let dilution = try XCTUnwrap(developer.dilutions.first { $0.ratio == entry.ratio })
            for paper in [classic, directPositive] {
                let time = dilution.timeRange(for: paper, temperatureCelsius: 20, chemical: developer)
                let label = "\(entry.id) \(entry.ratio) \(paper.id)"
                XCTAssertEqual(time.minimum...time.maximum, entry.range, label)
                XCTAssertEqual(time.recommended, entry.seconds, label)
            }
        }
    }

    /// A capacity printed as a range is stored at its lower end, so a bath is never
    /// shown fresher than the maker promises. Kentmere: developer 100–150 / 75–100,
    /// fixer 1+9 60–75 / 30–40, fixer 1+4 75–100 / 30–50 sheets 8x10 in per litre.
    func testCapacityRangesAreStoredAtTheirLowerEnd() throws {
        let sheet = 0.2032 * 0.254
        let expected: [(id: String, ratio: String, resin: Double, fiber: Double)] = [
            ("kentmere-paper-developer", "1+9", 100, 75),
            ("kentmere-fixer", "1+9", 60, 30),
            ("kentmere-fixer", "1+4", 75, 30)
        ]
        for entry in expected {
            let capacity = try capacities(entry.id, entry.ratio)
            let label = "\(entry.id) \(entry.ratio)"
            XCTAssertEqual(try XCTUnwrap(capacity[.resinCoated]), entry.resin * sheet, accuracy: 0.06, label)
            XCTAssertEqual(try XCTUnwrap(capacity[.fiberBased]), entry.fiber * sheet, accuracy: 0.06, label)
        }
    }
}
