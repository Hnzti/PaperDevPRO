import XCTest
@testable import PaperDev

/// Presets are the user's own work: the tests make sure saving, replacing and deleting
/// do what the buttons say, and that a damaged or outdated record costs as little as
/// possible. Every test runs on its own `UserDefaults` suite.
@MainActor
final class PresetStoreTests: XCTestCase {
    private static let presetsKey = "developmentPresets"
    private static let backupKey = "developmentPresets.unreadableBackup"

    private func withIsolatedDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "PresetStoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    private func session(paperAt index: Int) -> DevelopmentSession {
        var session = DarkroomCatalog.defaultSession
        let paper = DarkroomCatalog.papers[index]
        session.paper = paper
        session.paperSize = paper.availableSizes[0]
        return session
    }

    // MARK: - Slots

    func testSlotNamesAreTheLettersAToZ() {
        XCTAssertEqual(DevelopmentPreset.alphabetLetters.count, 26)
        XCTAssertEqual(DevelopmentPreset.alphabetLetters.first, "A")
        XCTAssertEqual(DevelopmentPreset.alphabetLetters.last, "Z")
        XCTAssertEqual(Set(DevelopmentPreset.alphabetLetters).count, 26)

        for letter in DevelopmentPreset.alphabetLetters {
            XCTAssertEqual(DevelopmentPreset.letter(from: DevelopmentPreset.displayName(for: letter)), letter)
        }
    }

    func testOnlyASingleCapitalLetterIsASlot() {
        for name in ["Preset AA", "Preset a", "Preset 1", "Preset ", "Preset", "Moje nastavení", "preset A", "Preset Á"] {
            XCTAssertNil(DevelopmentPreset.letter(from: name), name)
        }
    }

    // MARK: - Saving, replacing, deleting

    func testSavingFillsTheSlotAndKeepsTheListInAlphabeticalOrder() throws {
        try withIsolatedDefaults { defaults in
            let store = PresetStore(defaults: defaults)
            XCTAssertTrue(store.presets.isEmpty)
            XCTAssertNil(store.preset(forLetter: "A"))

            store.save(letter: "Z", session: session(paperAt: 0))
            store.save(letter: "A", session: session(paperAt: 1))
            store.save(letter: "C", session: session(paperAt: 2))

            XCTAssertEqual(store.presets.compactMap(\.letter), ["A", "C", "Z"])
            XCTAssertEqual(store.preset(forLetter: "A")?.session.paper.id, DarkroomCatalog.papers[1].id)
            XCTAssertEqual(store.preset(forLetter: "C")?.session.paper.id, DarkroomCatalog.papers[2].id)
            XCTAssertEqual(store.preset(forLetter: "Z")?.session.paper.id, DarkroomCatalog.papers[0].id)
            XCTAssertNil(store.preset(forLetter: "B"))
        }
    }

    func testSavingIntoAFilledSlotReplacesItInsteadOfAddingASecondOne() throws {
        try withIsolatedDefaults { defaults in
            let store = PresetStore(defaults: defaults)
            store.save(letter: "B", session: session(paperAt: 0))
            let original = try XCTUnwrap(store.preset(forLetter: "B"))

            store.save(letter: "B", session: session(paperAt: 3))

            XCTAssertEqual(store.presets.count, 1)
            let replaced = try XCTUnwrap(store.preset(forLetter: "B"))
            XCTAssertEqual(replaced.id, original.id)
            XCTAssertEqual(replaced.session.paper.id, DarkroomCatalog.papers[3].id)
        }
    }

    func testOverwriteChangesOnlyThatPreset() throws {
        try withIsolatedDefaults { defaults in
            let store = PresetStore(defaults: defaults)
            store.save(letter: "A", session: session(paperAt: 0))
            store.save(letter: "B", session: session(paperAt: 1))
            let presetA = try XCTUnwrap(store.preset(forLetter: "A"))

            store.overwrite(presetA, with: session(paperAt: 4))

            XCTAssertEqual(store.preset(forLetter: "A")?.session.paper.id, DarkroomCatalog.papers[4].id)
            XCTAssertEqual(store.preset(forLetter: "B")?.session.paper.id, DarkroomCatalog.papers[1].id)
            XCTAssertEqual(store.presets.count, 2)
        }
    }

    func testOverwritingAPresetThatIsGoneDoesNothing() throws {
        try withIsolatedDefaults { defaults in
            let store = PresetStore(defaults: defaults)
            store.save(letter: "A", session: session(paperAt: 0))
            let deleted = try XCTUnwrap(store.preset(forLetter: "A"))
            store.delete(deleted)

            store.overwrite(deleted, with: session(paperAt: 1))

            XCTAssertTrue(store.presets.isEmpty)
        }
    }

    func testDeleteEmptiesOnlyThatSlot() throws {
        try withIsolatedDefaults { defaults in
            let store = PresetStore(defaults: defaults)
            store.save(letter: "A", session: session(paperAt: 0))
            store.save(letter: "B", session: session(paperAt: 1))

            store.delete(try XCTUnwrap(store.preset(forLetter: "A")))

            XCTAssertNil(store.preset(forLetter: "A"))
            XCTAssertEqual(store.presets.compactMap(\.letter), ["B"])

            // The freed slot can be used again.
            store.save(letter: "A", session: session(paperAt: 2))
            XCTAssertEqual(store.presets.compactMap(\.letter), ["A", "B"])
        }
    }

    // MARK: - Persistence

    func testPresetsSurviveARelaunchWithEverythingTheUserSet() throws {
        try withIsolatedDefaults { defaults in
            var custom = session(paperAt: 1)
            custom.developerVolumeMilliliters = 750
            custom.developerTemperatureCelsius = 22
            custom.transferAfterFixerDuration = 17
            custom.washTemperatureCelsius = 15
            custom.isTestStripWashEnabled = true
            custom.phaseDurationOverrides = [.developer: 95, .wash: 240]

            let first = PresetStore(defaults: defaults)
            first.save(letter: "M", session: custom)
            first.save(letter: "D", session: session(paperAt: 0))

            let relaunched = PresetStore(defaults: defaults)

            XCTAssertEqual(relaunched.presets, first.presets)
            XCTAssertEqual(relaunched.preset(forLetter: "M")?.session, custom)
        }
    }

    func testDeletingAndOverwritingAreStoredToo() throws {
        try withIsolatedDefaults { defaults in
            let first = PresetStore(defaults: defaults)
            first.save(letter: "A", session: session(paperAt: 0))
            first.save(letter: "B", session: session(paperAt: 1))
            first.delete(try XCTUnwrap(first.preset(forLetter: "A")))
            first.overwrite(try XCTUnwrap(first.preset(forLetter: "B")), with: session(paperAt: 5))

            let relaunched = PresetStore(defaults: defaults)

            XCTAssertEqual(relaunched.presets.compactMap(\.letter), ["B"])
            XCTAssertEqual(relaunched.preset(forLetter: "B")?.session.paper.id, DarkroomCatalog.papers[5].id)
        }
    }

    /// A datasheet correction shipped in an update has to reach presets saved before it.
    func testLoadedPresetsAreReboundToTheCurrentCatalog() throws {
        try withIsolatedDefaults { defaults in
            var stale = session(paperAt: 0)
            let current = stale.developer
            let outdatedDilution = ChemicalDilution(
                ratio: stale.developerDilution.ratio,
                timeRules: [
                    ProcessingTimeRule(
                        paperType: stale.paper.type,
                        temperatureCelsius: 20,
                        timeRange: TimeRange(seconds: 7)
                    )
                ]
            )
            stale.developer = Chemical(
                id: current.id,
                manufacturer: current.manufacturer,
                name: "Name before the correction",
                role: current.role,
                dilutions: [outdatedDilution]
            )
            stale.developerDilution = outdatedDilution
            stale.developerVolumeMilliliters = 1_500

            PresetStore(defaults: defaults).save(letter: "A", session: stale)
            let loaded = try XCTUnwrap(PresetStore(defaults: defaults).preset(forLetter: "A"))

            XCTAssertEqual(loaded.session.developer, current)
            XCTAssertEqual(
                loaded.session.developerDilution,
                current.dilutions.first { $0.normalizedRatio == outdatedDilution.normalizedRatio }
            )
            XCTAssertEqual(loaded.session.developerVolumeMilliliters, 1_500)
        }
    }

    // MARK: - Damaged or outdated data

    func testPresetsWithAFreeNameFromOldBuildsAreLeftOut() throws {
        try withIsolatedDefaults { defaults in
            let stored = [
                DevelopmentPreset(name: "Moje oblíbené", session: session(paperAt: 0)),
                DevelopmentPreset(name: "Preset Q", session: session(paperAt: 1)),
                DevelopmentPreset(name: "Preset B", session: session(paperAt: 2))
            ]
            defaults.set(try JSONEncoder().encode(stored), forKey: Self.presetsKey)

            let store = PresetStore(defaults: defaults)

            XCTAssertEqual(store.presets.compactMap(\.letter), ["B", "Q"])
            XCTAssertEqual(store.presets.count, 2)
        }
    }

    func testOneUnreadablePresetDoesNotTakeTheOthersWithIt() throws {
        try withIsolatedDefaults { defaults in
            let good = DevelopmentPreset(name: "Preset C", session: session(paperAt: 1))
            let goodJSON = String(decoding: try JSONEncoder().encode(good), as: UTF8.self)
            let json = "[{\"id\": 12, \"name\": \"Preset A\"}, \(goodJSON), {\"from\": \"a newer build\"}]"
            defaults.set(Data(json.utf8), forKey: Self.presetsKey)

            let store = PresetStore(defaults: defaults)

            XCTAssertEqual(store.presets.map(\.id), [good.id])
            XCTAssertEqual(store.preset(forLetter: "C")?.session.paper.id, DarkroomCatalog.papers[1].id)
            XCTAssertNil(defaults.data(forKey: Self.backupKey))
        }
    }

    /// When nothing at all can be read, the raw data is kept aside so that a later
    /// build can still recover it.
    func testWhollyUnreadableDataIsKeptAsABackup() throws {
        try withIsolatedDefaults { defaults in
            let garbage = Data("[{\"from\": \"a newer build\"}]".utf8)
            defaults.set(garbage, forKey: Self.presetsKey)

            let store = PresetStore(defaults: defaults)

            XCTAssertTrue(store.presets.isEmpty)
            XCTAssertEqual(defaults.data(forKey: Self.backupKey), garbage)

            // The store still works after that.
            store.save(letter: "A", session: session(paperAt: 0))
            XCTAssertEqual(PresetStore(defaults: defaults).presets.compactMap(\.letter), ["A"])
        }
    }

    /// Renaming the key would silently drop every user's presets on update.
    func testStorageKeyStaysTheSame() throws {
        try withIsolatedDefaults { defaults in
            PresetStore(defaults: defaults).save(letter: "A", session: session(paperAt: 0))

            let stored = try JSONDecoder().decode(
                [DevelopmentPreset].self,
                from: try XCTUnwrap(defaults.data(forKey: Self.presetsKey))
            )
            XCTAssertEqual(stored.map(\.name), ["Preset A"])
        }
    }
}
