import XCTest
@testable import PaperDev

/// The usage ledger decides what the "Použito" and "Vydatnost" rows show, and it is
/// the only record of how worn a bath is. Every test runs on its own `UserDefaults`
/// suite, so nothing here touches the ledger of the installed app.
@MainActor
final class ChemicalUsageStoreTests: XCTestCase {
    private static let entriesKey = "chemicalUsageEntries"
    private static let volumesKey = "chemicalUsageVolumes"
    private static let legacyCountsKey = "chemicalUsageCounts"

    private func withIsolatedDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "ChemicalUsageStoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    private func paper(_ type: PaperType) throws -> Paper {
        try XCTUnwrap(DarkroomCatalog.papers.first { $0.type == type })
    }

    /// The default setup on the largest sheet of its paper, so one sheet is a visible
    /// share of a one-litre bath.
    private func largeSheetSession() throws -> DevelopmentSession {
        var session = DarkroomCatalog.defaultSession
        session.paperSize = try XCTUnwrap(
            session.paper.availableSizes.max { $0.areaSquareMeters < $1.areaSquareMeters }
        )
        return session
    }

    private func storedKey(_ chemical: Chemical, ratio: String) -> String {
        "\(chemical.id)|\(ratio)"
    }

    // MARK: - Recording

    func testCompletedCycleCountsEveryRequiredBathOnce() throws {
        try withIsolatedDefaults { defaults in
            let store = ChemicalUsageStore(defaults: defaults)
            let session = DarkroomCatalog.defaultSession

            store.recordCompletedCycle(for: session)

            XCTAssertEqual(store.count(for: session.developer, dilution: session.developerDilution), 1)
            XCTAssertEqual(store.count(for: session.stopBath, dilution: session.stopBathDilution), 1)
            XCTAssertEqual(store.count(for: session.fixer, dilution: session.fixerDilution), 1)
            XCTAssertEqual(store.usages.values.map(\.count).reduce(0, +), 3)

            let entry = try XCTUnwrap(
                store.entries(for: session.developer, dilution: session.developerDilution).first
            )
            XCTAssertEqual(entry.paperID, session.paper.id)
            XCTAssertEqual(entry.paperType, session.paper.type)
            XCTAssertEqual(entry.areaSquareMeters, session.paperSize.areaSquareMeters)
        }
    }

    func testOptionalBathsAreCountedOnlyWhenTheyTakePart() throws {
        try withIsolatedDefaults { defaults in
            let store = ChemicalUsageStore(defaults: defaults)
            let fiber = try paper(.fiberBased)
            let resin = try paper(.resinCoated)
            let washAid = try XCTUnwrap(DarkroomCatalog.washAids.first)
            let toner = try XCTUnwrap(DarkroomCatalog.toners.first)
            let stabilizer = try XCTUnwrap(DarkroomCatalog.stabilizers.first)

            var session = DarkroomCatalog.defaultSession
            session.paper = fiber
            session.paperSize = fiber.availableSizes[0]
            session.isWashAidEnabled = true
            session.washAid = washAid
            session.washAidDilution = washAid.dilutions[0]
            session.isToningEnabled = true
            session.toner = toner
            session.tonerDilution = toner.dilutions[0]
            session.isStabilizingEnabled = true
            session.stabilizer = stabilizer
            session.stabilizerDilution = stabilizer.dilutions[0]

            store.recordCompletedCycle(for: session)

            XCTAssertEqual(store.count(for: washAid, dilution: washAid.dilutions[0]), 1)
            XCTAssertEqual(store.count(for: toner, dilution: toner.dilutions[0]), 1)
            XCTAssertEqual(store.count(for: stabilizer, dilution: stabilizer.dilutions[0]), 1)

            // Still chosen, but switched off – and a wash aid never runs on RC paper.
            var withoutOptionalBaths = session
            withoutOptionalBaths.paper = resin
            withoutOptionalBaths.paperSize = resin.availableSizes[0]
            withoutOptionalBaths.isToningEnabled = false
            withoutOptionalBaths.isStabilizingEnabled = false

            store.recordCompletedCycle(for: withoutOptionalBaths)

            XCTAssertEqual(store.count(for: washAid, dilution: washAid.dilutions[0]), 1)
            XCTAssertEqual(store.count(for: toner, dilution: toner.dilutions[0]), 1)
            XCTAssertEqual(store.count(for: stabilizer, dilution: stabilizer.dilutions[0]), 1)
            XCTAssertEqual(store.count(for: session.developer, dilution: session.developerDilution), 2)
        }
    }

    func testEveryDilutionOfAChemicalHasItsOwnLedger() throws {
        try withIsolatedDefaults { defaults in
            let store = ChemicalUsageStore(defaults: defaults)
            let developer = try XCTUnwrap(DarkroomCatalog.developers.first { $0.dilutions.count > 1 })
            var session = DarkroomCatalog.defaultSession
            session.developer = developer
            session.developerDilution = developer.dilutions[0]

            store.recordCompletedCycle(for: session)
            store.recordCompletedCycle(for: session)

            XCTAssertEqual(store.count(for: developer, dilution: developer.dilutions[0]), 2)
            XCTAssertEqual(store.count(for: developer, dilution: developer.dilutions[1]), 0)
        }
    }

    // MARK: - Persistence

    func testUsageAndVolumesSurviveARelaunch() throws {
        try withIsolatedDefaults { defaults in
            let session = DarkroomCatalog.defaultSession
            let first = ChemicalUsageStore(defaults: defaults)
            first.registerVolume(2, chemical: session.developer, dilution: session.developerDilution)
            first.recordCompletedCycle(for: session)
            first.recordCompletedCycle(for: session)

            let relaunched = ChemicalUsageStore(defaults: defaults)

            XCTAssertEqual(relaunched.usages, first.usages)
            XCTAssertEqual(relaunched.count(for: session.developer, dilution: session.developerDilution), 2)
            XCTAssertEqual(
                relaunched.registeredVolumeLiters(for: session.developer, dilution: session.developerDilution),
                2
            )
        }
    }

    /// Renaming a key would silently drop every user's history on update.
    func testStorageKeysStayTheSame() throws {
        try withIsolatedDefaults { defaults in
            let session = DarkroomCatalog.defaultSession
            let store = ChemicalUsageStore(defaults: defaults)
            store.registerVolume(1, chemical: session.developer, dilution: session.developerDilution)
            store.recordCompletedCycle(for: session)

            let entries = try JSONDecoder().decode(
                [String: [ChemicalUsageEntry]].self,
                from: try XCTUnwrap(defaults.data(forKey: Self.entriesKey))
            )
            let volumes = try JSONDecoder().decode(
                [String: Double].self,
                from: try XCTUnwrap(defaults.data(forKey: Self.volumesKey))
            )
            let key = "\(session.developer.id)|"
                + session.developerDilution.ratio.lowercased().replacingOccurrences(of: " ", with: "")

            XCTAssertEqual(entries[key]?.count, 1)
            XCTAssertEqual(volumes[key], 1)
        }
    }

    /// Older builds keyed on the ratio as it was typed ("1 + 9"), which gave one bath
    /// two histories. Both have to end up in the ledger the app reads today.
    func testDifferentSpellingsOfARatioAreMergedIntoOneLedger() throws {
        try withIsolatedDefaults { defaults in
            let developer = try XCTUnwrap(
                DarkroomCatalog.developers.first { $0.dilutions.contains { $0.ratio.contains("+") } }
            )
            let dilution = try XCTUnwrap(developer.dilutions.first { $0.ratio.contains("+") })
            let compact = dilution.ratio.replacingOccurrences(of: " ", with: "")
            let spaced = compact.replacingOccurrences(of: "+", with: " + ")
            let entry = ChemicalUsageEntry(paperType: .resinCoated, areaSquareMeters: 0.05)

            let stored = [
                storedKey(developer, ratio: spaced): [entry],
                storedKey(developer, ratio: compact): [entry, entry]
            ]
            defaults.set(try JSONEncoder().encode(stored), forKey: Self.entriesKey)
            defaults.set(["anything": 4], forKey: Self.legacyCountsKey)

            let store = ChemicalUsageStore(defaults: defaults)

            XCTAssertEqual(store.count(for: developer, dilution: dilution), 3)
            XCTAssertEqual(store.usages.count, 1)
            XCTAssertNil(defaults.object(forKey: Self.legacyCountsKey))
        }
    }

    func testOneUnreadableEntryDoesNotWipeTheHistory() throws {
        try withIsolatedDefaults { defaults in
            let session = DarkroomCatalog.defaultSession
            let key = storedKey(
                session.developer,
                ratio: session.developerDilution.ratio.lowercased().replacingOccurrences(of: " ", with: "")
            )
            let json = """
            {"\(key)": [
                {"paperType": "RC", "areaSquareMeters": 0.05},
                {"paperType": "not a paper type", "areaSquareMeters": 0.05},
                {"areaSquareMeters": "oops"},
                {"paperType": "FB", "areaSquareMeters": 0.12, "paperID": "some-paper"}
            ]}
            """
            defaults.set(Data(json.utf8), forKey: Self.entriesKey)

            let store = ChemicalUsageStore(defaults: defaults)
            let entries = store.entries(for: session.developer, dilution: session.developerDilution)

            XCTAssertEqual(entries.map(\.paperType), [.resinCoated, .fiberBased])
            XCTAssertEqual(entries.last?.paperID, "some-paper")
        }
    }

    func testUnreadableStorageStartsEmptyAndKeepsWorking() throws {
        try withIsolatedDefaults { defaults in
            defaults.set(Data("this is not JSON".utf8), forKey: Self.entriesKey)
            defaults.set(Data("neither is this".utf8), forKey: Self.volumesKey)
            let session = DarkroomCatalog.defaultSession

            let store = ChemicalUsageStore(defaults: defaults)
            XCTAssertTrue(store.usages.isEmpty)
            XCTAssertTrue(store.volumeLiters.isEmpty)

            store.recordCompletedCycle(for: session)
            XCTAssertEqual(store.count(for: session.developer, dilution: session.developerDilution), 1)
        }
    }

    // MARK: - Reset

    func testResetClearsOnlyThatBathAndForgetsItsVolume() throws {
        try withIsolatedDefaults { defaults in
            let session = DarkroomCatalog.defaultSession
            let store = ChemicalUsageStore(defaults: defaults)
            store.registerVolume(2, chemical: session.developer, dilution: session.developerDilution)
            store.registerVolume(3, chemical: session.fixer, dilution: session.fixerDilution)
            store.recordCompletedCycle(for: session)

            store.reset(chemical: session.developer, dilution: session.developerDilution)

            XCTAssertEqual(store.count(for: session.developer, dilution: session.developerDilution), 0)
            XCTAssertNil(store.registeredVolumeLiters(for: session.developer, dilution: session.developerDilution))
            XCTAssertEqual(store.count(for: session.stopBath, dilution: session.stopBathDilution), 1)
            XCTAssertEqual(store.count(for: session.fixer, dilution: session.fixerDilution), 1)
            XCTAssertEqual(store.registeredVolumeLiters(for: session.fixer, dilution: session.fixerDilution), 3)

            let relaunched = ChemicalUsageStore(defaults: defaults)
            XCTAssertEqual(relaunched.count(for: session.developer, dilution: session.developerDilution), 0)
            XCTAssertNil(
                relaunched.registeredVolumeLiters(for: session.developer, dilution: session.developerDilution)
            )
            XCTAssertEqual(relaunched.count(for: session.fixer, dilution: session.fixerDilution), 1)
        }
    }

    // MARK: - Volume

    /// 1 l with some paper through it + 1 l fresh = 2 l that is half as worn.
    func testToppingUpKeepsTheRecordedAreaSoTheBathIsHalfAsWorn() throws {
        try withIsolatedDefaults { defaults in
            let session = try largeSheetSession()
            let developer = session.developer
            let dilution = session.developerDilution
            let store = ChemicalUsageStore(defaults: defaults)

            store.registerVolume(1, chemical: developer, dilution: dilution)
            store.recordCompletedCycle(for: session)
            let recorded = store.entries(for: developer, dilution: dilution)
            let before = try XCTUnwrap(
                dilution.capacityPercent(usages: recorded, workingSolutionLiters: 1)
            )
            XCTAssertLessThan(before, 100, "The sheet must take a visible share of the bath")

            store.registerVolume(2, chemical: developer, dilution: dilution)

            XCTAssertEqual(store.entries(for: developer, dilution: dilution), recorded)
            XCTAssertEqual(store.registeredVolumeLiters(for: developer, dilution: dilution), 2)
            let after = try XCTUnwrap(
                dilution.capacityPercent(usages: recorded, workingSolutionLiters: 2)
            )
            XCTAssertGreaterThan(after, before)
            XCTAssertEqual(Double(100 - after), Double(100 - before) / 2, accuracy: 1)
        }
    }

    /// Pouring half of a bath away refreshes nothing: what is left is as worn as before.
    func testPouringOutShrinksTheAreaSoThePercentageStays() throws {
        try withIsolatedDefaults { defaults in
            let session = try largeSheetSession()
            let developer = session.developer
            let dilution = session.developerDilution
            let store = ChemicalUsageStore(defaults: defaults)

            store.registerVolume(2, chemical: developer, dilution: dilution)
            store.recordCompletedCycle(for: session)
            store.recordCompletedCycle(for: session)
            let recorded = store.entries(for: developer, dilution: dilution)
            let before = try XCTUnwrap(
                dilution.capacityPercent(usages: recorded, workingSolutionLiters: 2)
            )

            store.registerVolume(1, chemical: developer, dilution: dilution)

            let scaled = store.entries(for: developer, dilution: dilution)
            XCTAssertEqual(scaled.count, 2)
            for (old, new) in zip(recorded, scaled) {
                XCTAssertEqual(new.areaSquareMeters, old.areaSquareMeters / 2, accuracy: 1e-12)
                XCTAssertEqual(new.paperID, old.paperID)
                XCTAssertEqual(new.paperType, old.paperType)
            }
            let after = try XCTUnwrap(
                dilution.capacityPercent(usages: scaled, workingSolutionLiters: 1)
            )
            XCTAssertEqual(after, before)

            let relaunched = ChemicalUsageStore(defaults: defaults)
            XCTAssertEqual(relaunched.entries(for: developer, dilution: dilution), scaled)
            XCTAssertEqual(relaunched.registeredVolumeLiters(for: developer, dilution: dilution), 1)
        }
    }

    func testFirstRegistrationAndAnUnchangedVolumeLeaveTheLedgerAlone() throws {
        try withIsolatedDefaults { defaults in
            let session = try largeSheetSession()
            let developer = session.developer
            let dilution = session.developerDilution
            let store = ChemicalUsageStore(defaults: defaults)

            // Paper went through before any volume was known (data from an older build).
            store.recordCompletedCycle(for: session)
            let recorded = store.entries(for: developer, dilution: dilution)

            store.registerVolume(0.5, chemical: developer, dilution: dilution)
            XCTAssertEqual(store.entries(for: developer, dilution: dilution), recorded)

            store.registerVolume(0.5, chemical: developer, dilution: dilution)
            XCTAssertEqual(store.entries(for: developer, dilution: dilution), recorded)
            XCTAssertEqual(store.registeredVolumeLiters(for: developer, dilution: dilution), 0.5)
        }
    }

    func testZeroOrNegativeVolumeIsIgnored() throws {
        try withIsolatedDefaults { defaults in
            let session = try largeSheetSession()
            let developer = session.developer
            let dilution = session.developerDilution
            let store = ChemicalUsageStore(defaults: defaults)
            store.registerVolume(1, chemical: developer, dilution: dilution)
            store.recordCompletedCycle(for: session)
            let recorded = store.entries(for: developer, dilution: dilution)

            store.registerVolume(0, chemical: developer, dilution: dilution)
            store.registerVolume(-2, chemical: developer, dilution: dilution)

            XCTAssertEqual(store.registeredVolumeLiters(for: developer, dilution: dilution), 1)
            XCTAssertEqual(store.entries(for: developer, dilution: dilution), recorded)
        }
    }

    func testVolumesOfDifferentBathsDoNotMix() throws {
        try withIsolatedDefaults { defaults in
            let session = try largeSheetSession()
            let store = ChemicalUsageStore(defaults: defaults)
            store.registerVolume(2, chemical: session.developer, dilution: session.developerDilution)
            store.registerVolume(2, chemical: session.fixer, dilution: session.fixerDilution)
            store.recordCompletedCycle(for: session)
            let fixerEntries = store.entries(for: session.fixer, dilution: session.fixerDilution)

            store.registerVolume(1, chemical: session.developer, dilution: session.developerDilution)

            XCTAssertEqual(store.entries(for: session.fixer, dilution: session.fixerDilution), fixerEntries)
            XCTAssertEqual(store.registeredVolumeLiters(for: session.fixer, dilution: session.fixerDilution), 2)
        }
    }

    // MARK: - Revising a finished sheet

    func testRevisingMovesTheRecordToTheChemistryTheSheetReallySaw() throws {
        try withIsolatedDefaults { defaults in
            let store = ChemicalUsageStore(defaults: defaults)
            let old = DarkroomCatalog.defaultSession
            let otherDeveloper = try XCTUnwrap(
                DarkroomCatalog.developers.first { $0.id != old.developer.id }
            )
            var new = old
            new.developer = otherDeveloper
            new.developerDilution = otherDeveloper.dilutions[0]

            store.recordCompletedCycle(for: old)
            store.reviseCompletedCycle(from: old, to: new)

            XCTAssertEqual(store.count(for: old.developer, dilution: old.developerDilution), 0)
            XCTAssertEqual(store.count(for: otherDeveloper, dilution: otherDeveloper.dilutions[0]), 1)
            XCTAssertEqual(store.count(for: old.stopBath, dilution: old.stopBathDilution), 1)
            XCTAssertEqual(store.count(for: old.fixer, dilution: old.fixerDilution), 1)

            let relaunched = ChemicalUsageStore(defaults: defaults)
            XCTAssertEqual(relaunched.usages.filter { !$0.value.isEmpty }, store.usages.filter { !$0.value.isEmpty })
        }
    }

    func testRevisingOneSheetLeavesOtherSheetsOfTheSameSizeAlone() throws {
        try withIsolatedDefaults { defaults in
            let store = ChemicalUsageStore(defaults: defaults)
            let old = DarkroomCatalog.defaultSession
            var new = old
            new.paperSize = try XCTUnwrap(
                old.paper.availableSizes.first { $0.id != old.paperSize.id }
            )

            store.recordCompletedCycle(for: old)
            store.recordCompletedCycle(for: old)
            store.reviseCompletedCycle(from: old, to: new)

            let areas = store.entries(for: old.developer, dilution: old.developerDilution)
                .map(\.areaSquareMeters)
                .sorted()
            XCTAssertEqual(
                areas,
                [old.paperSize.areaSquareMeters, new.paperSize.areaSquareMeters].sorted()
            )
        }
    }
}
