import XCTest
@testable import PaperDev

/// Settings, and the unit conversions every screen shows through them. Every test runs
/// on its own `UserDefaults` suite. The switches that reach into the system (screen
/// brightness, idle timer) are only read back here, never flipped, so running the tests
/// does not dim or wake the machine.
@MainActor
final class DarkroomSettingsStoreTests: XCTestCase {
    private enum Key {
        static let sound = "settings.soundEnabled"
        static let haptics = "settings.hapticsEnabled"
        static let keepScreenOn = "settings.keepScreenOn"
        static let brightnessEnabled = "settings.darkroomBrightnessEnabled"
        static let brightness = "settings.darkroomBrightness"
        static let keepBrightnessAfterExit = "settings.keepDarkroomBrightnessAfterExit"
        static let transferSeconds = "settings.defaultTransferSeconds"
        static let temperatureUnit = "settings.temperatureUnit"
        static let unitSystem = "settings.unitSystem"
        static let language = "settings.language"
    }

    private func withIsolatedDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "DarkroomSettingsStoreTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    private func makeStore(
        _ defaults: UserDefaults,
        temperature: TemperatureUnit = .celsius,
        units: UnitSystem = .metric
    ) -> DarkroomSettingsStore {
        let store = DarkroomSettingsStore(defaults: defaults)
        store.temperatureUnit = temperature
        store.unitSystem = units
        return store
    }

    // MARK: - Defaults and persistence

    func testFirstLaunchDefaults() throws {
        try withIsolatedDefaults { defaults in
            let store = DarkroomSettingsStore(defaults: defaults)

            XCTAssertTrue(store.isSoundEnabled)
            XCTAssertTrue(store.isHapticsEnabled)
            XCTAssertTrue(store.keepScreenOn)
            XCTAssertFalse(store.isDarkroomBrightnessEnabled)
            XCTAssertEqual(store.darkroomBrightness, 0.2)
            XCTAssertFalse(store.keepDarkroomBrightnessAfterExit)
            XCTAssertEqual(store.defaultTransferSeconds, 10)
            XCTAssertEqual(store.language, AppLanguage.preferredFromSystem())
        }
    }

    func testChangedSettingsSurviveARelaunch() throws {
        try withIsolatedDefaults { defaults in
            let first = DarkroomSettingsStore(defaults: defaults)
            first.isSoundEnabled = false
            first.isHapticsEnabled = false
            first.defaultTransferSeconds = 25
            first.temperatureUnit = .fahrenheit
            first.unitSystem = .imperial
            first.language = .german

            let relaunched = DarkroomSettingsStore(defaults: defaults)

            XCTAssertFalse(relaunched.isSoundEnabled)
            XCTAssertFalse(relaunched.isHapticsEnabled)
            XCTAssertEqual(relaunched.defaultTransferSeconds, 25)
            XCTAssertEqual(relaunched.temperatureUnit, .fahrenheit)
            XCTAssertEqual(relaunched.unitSystem, .imperial)
            XCTAssertEqual(relaunched.language, .german)
            XCTAssertEqual(relaunched.copy.settingsTitle, AppCopy(language: .german).settingsTitle)
            XCTAssertNotEqual(relaunched.copy.settingsTitle, AppCopy(language: .english).settingsTitle)
        }
    }

    /// Renaming a key would reset that setting for every user on update.
    func testStorageKeysStayTheSame() throws {
        try withIsolatedDefaults { defaults in
            let store = DarkroomSettingsStore(defaults: defaults)
            store.isSoundEnabled = false
            store.isHapticsEnabled = false
            store.defaultTransferSeconds = 33
            store.temperatureUnit = .fahrenheit
            store.unitSystem = .imperial
            store.language = .japanese

            XCTAssertEqual(defaults.object(forKey: Key.sound) as? Bool, false)
            XCTAssertEqual(defaults.object(forKey: Key.haptics) as? Bool, false)
            XCTAssertEqual(defaults.object(forKey: Key.transferSeconds) as? Int, 33)
            XCTAssertEqual(defaults.string(forKey: Key.temperatureUnit), "fahrenheit")
            XCTAssertEqual(defaults.string(forKey: Key.unitSystem), "imperial")
            XCTAssertEqual(defaults.string(forKey: Key.language), "ja")
        }
    }

    func testStoredSwitchesAreReadBack() throws {
        try withIsolatedDefaults { defaults in
            defaults.set(false, forKey: Key.keepScreenOn)
            defaults.set(true, forKey: Key.brightnessEnabled)
            defaults.set(0.35, forKey: Key.brightness)
            defaults.set(true, forKey: Key.keepBrightnessAfterExit)

            let store = DarkroomSettingsStore(defaults: defaults)

            XCTAssertFalse(store.keepScreenOn)
            XCTAssertTrue(store.isDarkroomBrightnessEnabled)
            XCTAssertEqual(store.darkroomBrightness, 0.35)
            XCTAssertTrue(store.keepDarkroomBrightnessAfterExit)
        }
    }

    func testStoredValuesOutOfRangeAreBroughtBackIntoRange() throws {
        try withIsolatedDefaults { defaults in
            defaults.set(500, forKey: Key.transferSeconds)
            defaults.set(7.0, forKey: Key.brightness)
            var store = DarkroomSettingsStore(defaults: defaults)
            XCTAssertEqual(store.defaultTransferSeconds, 120)
            XCTAssertEqual(store.darkroomBrightness, 1)

            defaults.set(-5, forKey: Key.transferSeconds)
            defaults.set(0.0, forKey: Key.brightness)
            store = DarkroomSettingsStore(defaults: defaults)
            XCTAssertEqual(store.defaultTransferSeconds, 0)
            XCTAssertEqual(store.darkroomBrightness, 0.05)
        }
    }

    func testUnknownStoredChoicesFallBackToTheFirstLaunchDefaults() throws {
        try withIsolatedDefaults { fresh in
            try withIsolatedDefaults { defaults in
                let expected = DarkroomSettingsStore(defaults: fresh)
                defaults.set("kelvin", forKey: Key.temperatureUnit)
                defaults.set("nautical", forKey: Key.unitSystem)
                defaults.set("tlh", forKey: Key.language)

                let store = DarkroomSettingsStore(defaults: defaults)

                XCTAssertEqual(store.temperatureUnit, expected.temperatureUnit)
                XCTAssertEqual(store.unitSystem, expected.unitSystem)
                XCTAssertEqual(store.language, expected.language)
            }
        }
    }

    func testDefaultTransferReachesANewSetup() {
        let shared = DarkroomSettingsStore.shared
        let original = shared.defaultTransferSeconds
        defer { shared.defaultTransferSeconds = original }

        shared.defaultTransferSeconds = 37
        let session = DarkroomCatalog.configuredDefaultSession

        XCTAssertEqual(session.transferAfterDeveloperDuration, 37)
        XCTAssertEqual(session.transferAfterStopBathDuration, 37)
        XCTAssertEqual(session.transferAfterFixerDuration, 37)
        XCTAssertEqual(session.transferAfterWashDuration, 37)
        XCTAssertEqual(session.transferAfterToningDuration, 37)
    }

    // MARK: - Temperature

    func testTemperatureIsShownInTheChosenUnit() throws {
        try withIsolatedDefaults { defaults in
            let store = makeStore(defaults, temperature: .celsius)
            XCTAssertEqual(store.formatTemperature(20), "20 °C")
            XCTAssertEqual(store.displayedTemperature(fromCelsius: 20), 20)
            XCTAssertEqual(store.celsius(fromDisplayed: 20), 20)

            store.temperatureUnit = .fahrenheit
            XCTAssertEqual(store.formatTemperature(20), "68 °F")
            XCTAssertEqual(store.formatTemperature(25), "77 °F")
            XCTAssertEqual(store.formatTemperature(0), "32 °F")
            XCTAssertEqual(store.displayedTemperature(fromCelsius: 20), 68, accuracy: 1e-9)
            XCTAssertEqual(store.celsius(fromDisplayed: 68), 20, accuracy: 1e-9)
        }
    }

    func testFahrenheitConversionRoundTrips() throws {
        try withIsolatedDefaults { defaults in
            let store = makeStore(defaults, temperature: .fahrenheit)

            for celsius in stride(from: 10.0, through: 40.0, by: 0.5) {
                let displayed = store.displayedTemperature(fromCelsius: celsius)
                XCTAssertEqual(store.celsius(fromDisplayed: displayed), celsius, accuracy: 1e-9)
            }
        }
    }

    func testCelsiusWheelShowsTheCandidatesUnchanged() throws {
        try withIsolatedDefaults { defaults in
            let store = makeStore(defaults, temperature: .celsius)
            let candidates: [Double] = [18, 19, 20, 21, 22]

            XCTAssertEqual(store.temperaturePickerValues(celsius: candidates, documented: [20]), candidates)
            XCTAssertEqual(store.temperaturePickerValues(celsius: []), [])
        }
    }

    /// In °F the wheel steps by whole degrees, and the temperatures the datasheet prints
    /// stay reachable even when they are not a whole °F (21 °C = 69.8 °F).
    func testFahrenheitWheelStepsByWholeDegreesAndKeepsDatasheetTemperatures() throws {
        try withIsolatedDefaults { defaults in
            let store = makeStore(defaults, temperature: .fahrenheit)
            let candidates = (18...24).map(Double.init)

            let values = store.temperaturePickerValues(celsius: candidates, documented: [20, 21, 30])
            let displayed = values.map { store.displayedTemperature(fromCelsius: $0) }

            XCTAssertEqual(values, values.sorted())
            XCTAssertEqual(Set(values.map { Int(($0 * 1_000).rounded()) }).count, values.count)
            XCTAssertTrue(values.allSatisfy { $0 >= 18 && $0 <= 24 })

            // 18 °C = 64.4 °F and 24 °C = 75.2 °F: whole degrees 65…75, plus 69.8.
            let wholeDegrees = displayed.filter { abs($0 - $0.rounded()) < 1e-6 }.map { Int($0.rounded()) }
            XCTAssertEqual(wholeDegrees, Array(65...75))
            XCTAssertEqual(values.count, 12)
            XCTAssertTrue(values.contains { abs($0 - 20) < 1e-9 })
            XCTAssertTrue(values.contains { abs($0 - 21) < 1e-9 })
            XCTAssertFalse(values.contains { abs($0 - 30) < 1e-9 })
        }
    }

    func testFahrenheitWheelWithoutAWholeDegreeInRangeKeepsTheCandidates() throws {
        try withIsolatedDefaults { defaults in
            let store = makeStore(defaults, temperature: .fahrenheit)

            // 20.2 °C = 68.36 °F: no whole °F lies inside a single-point range.
            XCTAssertEqual(store.temperaturePickerValues(celsius: [20.2]), [20.2])
            XCTAssertEqual(store.temperaturePickerValues(celsius: [20], documented: [20]), [20])
            XCTAssertEqual(store.temperaturePickerValues(celsius: []), [])
        }
    }

    // MARK: - Length

    func testLengthIsShownInTheChosenUnit() throws {
        try withIsolatedDefaults { defaults in
            let store = makeStore(defaults, units: .metric)
            XCTAssertEqual(store.formatLength(centimeters: 24), "24 cm")
            XCTAssertEqual(store.preferredLengthUnit, .centimeters)
            XCTAssertEqual(store.lengthUnitLabel, store.copy.centimetersUnit)

            store.unitSystem = .imperial
            XCTAssertEqual(store.formatLength(centimeters: 25.4), "10 in")
            XCTAssertEqual(store.formatLength(centimeters: 2.54 * 40), "40 in")
            XCTAssertEqual(store.preferredLengthUnit, .inches)
            XCTAssertEqual(store.lengthUnitLabel, store.copy.inchesUnit)
        }
    }

    /// The size is shown the way the datasheet prints it; the conversion is added only
    /// when the user works in the other unit.
    func testSizeKeepsTheDatasheetUnitAndAddsAConversionOnlyWhenNeeded() throws {
        try withIsolatedDefaults { defaults in
            let metricSheet = PaperSize(widthCentimeters: 18, heightCentimeters: 24)
            let inchSheet = PaperSize.inches(width: 8, height: 10)
            let store = makeStore(defaults, units: .metric)

            XCTAssertEqual(store.formatSize(metricSheet), "18 x 24 cm")
            XCTAssertEqual(
                store.formatSize(inchSheet),
                "8 x 10 in (\(inchSheet.displayName(in: .centimeters)))"
            )

            store.unitSystem = .imperial
            XCTAssertEqual(store.formatSize(inchSheet), "8 x 10 in")
            XCTAssertEqual(
                store.formatSize(metricSheet),
                "18 x 24 cm (\(metricSheet.displayName(in: .inches)))"
            )
        }
    }

    func testEveryCatalogSizeHasAReadableLabelInBothUnitSystems() throws {
        try withIsolatedDefaults { defaults in
            let store = makeStore(defaults, units: .metric)

            for system in UnitSystem.allCases {
                store.unitSystem = system
                for paper in DarkroomCatalog.papers {
                    for size in paper.availableSizes {
                        let label = store.formatSize(size)
                        XCTAssertTrue(label.hasPrefix(size.displayName), "\(paper.id) \(label)")
                        XCTAssertEqual(
                            label.contains("("),
                            size.nativeUnit != store.preferredLengthUnit,
                            "\(paper.id) \(label)"
                        )
                    }
                }
            }
        }
    }
}
