import Foundation
import Testing
@testable import BarNotes

@MainActor
@Suite struct PreferencesTests {
    let suiteName = "PreferencesTests-\(UUID())"
    let defaults: UserDefaults

    init() {
        defaults = UserDefaults(suiteName: suiteName)!
    }

    private func cleanUp() {
        defaults.removePersistentDomain(forName: suiteName)
    }

    @Test func fontSizeDefaultsTo15() {
        defer { cleanUp() }
        #expect(Preferences(defaults: defaults).fontSize == 15)
    }
}

extension PreferencesTests {
    @Test(arguments: [
        (start: 13.0, step: 1, expected: 14.0),
        (start: 13.0, step: -1, expected: 12.0),
        (start: 32.0, step: 1, expected: 32.0),
        (start: 9.0, step: -1, expected: 9.0),
    ])
    func stepFontSizeStopsAtTheLimits(start: Double, step: Int, expected: Double) {
        defer { cleanUp() }
        let preferences = Preferences(defaults: defaults)
        preferences.fontSize = start
        preferences.stepFontSize(by: step)
        #expect(preferences.fontSize == expected)
    }

    /// A size stored by an older build may be fractional. Stepping lands on the next
    /// whole point in that direction.
    @Test(arguments: [
        (start: 12.5, step: 1, expected: 13.0),
        (start: 12.5, step: -1, expected: 12.0),
        (start: 12.5, step: 2, expected: 14.0),
        (start: 31.5, step: 1, expected: 32.0),
        (start: 9.5, step: -1, expected: 9.0),
    ])
    func stepFontSizeLandsOnWholePoints(start: Double, step: Int, expected: Double) {
        defer { cleanUp() }
        let preferences = Preferences(defaults: defaults)
        preferences.fontSize = start
        preferences.stepFontSize(by: step)
        #expect(preferences.fontSize == expected)
    }

    @Test(arguments: [(set: 0.0, expected: 9.0), (set: 100.0, expected: 32.0), (set: 20.0, expected: 20.0)])
    func settingFontSizeDirectlyIsClamped(set: Double, expected: Double) {
        defer { cleanUp() }
        let preferences = Preferences(defaults: defaults)
        preferences.fontSize = set
        #expect(preferences.fontSize == expected)
    }

    @Test(arguments: [(stored: 18.0, expected: 18.0), (stored: 0.0, expected: 9.0), (stored: -4.0, expected: 9.0), (stored: 50.0, expected: 32.0)])
    func storedFontSizeLoadsClamped(stored: Double, expected: Double) {
        defer { cleanUp() }
        defaults.set(stored, forKey: "fontSize")
        #expect(Preferences(defaults: defaults).fontSize == expected)
    }

    @Test func fontSizeChangesPersistUnderTheExistingKey() {
        defer { cleanUp() }
        Preferences(defaults: defaults).stepFontSize(by: 1)
        #expect(defaults.double(forKey: "fontSize") == 16)
        #expect(Preferences(defaults: defaults).fontSize == 16)
    }
}

extension PreferencesTests {
    @Test func fontDesignDefaultsToSystem() {
        defer { cleanUp() }
        #expect(Preferences(defaults: defaults).fontDesign == .system)
    }

    @Test func storedFontDesignLoadsAndChangesPersist() {
        defer { cleanUp() }
        defaults.set("serif", forKey: "fontDesign")
        let preferences = Preferences(defaults: defaults)
        #expect(preferences.fontDesign == .serif)
        preferences.fontDesign = .monospace
        #expect(defaults.string(forKey: "fontDesign") == "monospace")
    }
}

extension PreferencesTests {
    @Test func themeMenuBarIconAndSettingsTabHaveDefaults() {
        defer { cleanUp() }
        let preferences = Preferences(defaults: defaults)
        #expect(preferences.theme == .sky)
        #expect(preferences.menuBarIcon == .pencil)
        #expect(preferences.settingsTab == .basic)
    }

    /// Indigo is no longer offered. Notes that used it become Lilac, not the default.
    @Test(arguments: [("indigo", ThemeColors.lilac), ("purple", .lilac), ("translucent", .translucent), ("notAColour", .sky)])
    func storedThemesFromEarlierVersionsStillLoad(stored: String, expected: ThemeColors) {
        defer { cleanUp() }
        defaults.set(stored, forKey: "bgColor")
        #expect(Preferences(defaults: defaults).theme == expected)
    }

    @Test func menuBarIconChoicesKeepAnIconFromAnEarlierVersion() {
        #expect(MenuBarIcon.choices(current: .pencil) == MenuBarIcon.offered)
        #expect(MenuBarIcon.choices(current: .paperClip) == MenuBarIcon.offered + [.paperClip])
    }

    @Test(arguments: ["notAnIcon", ""])
    func menuBarIconFallsBackOnAnUnknownStoredValue(stored: String) {
        defer { cleanUp() }
        defaults.set(stored, forKey: "menubarIcon")
        #expect(Preferences(defaults: defaults).menuBarIcon == .pencil)
    }

    @Test func storedThemeMenuBarIconAndSettingsTabLoadFromExistingKeys() {
        defer { cleanUp() }
        defaults.set("pink", forKey: "bgColor")
        defaults.set("scribble", forKey: "menubarIcon")
        defaults.set("tipJar", forKey: "settingsTab")
        let preferences = Preferences(defaults: defaults)
        #expect(preferences.theme == .rose)
        #expect(preferences.menuBarIcon == .scribble)
        #expect(preferences.settingsTab == .tipJar)
    }

    @Test func themeMenuBarIconAndSettingsTabPersistUnderExistingKeys() {
        defer { cleanUp() }
        let preferences = Preferences(defaults: defaults)
        preferences.theme = .translucent
        preferences.menuBarIcon = .cursor
        preferences.settingsTab = .about
        #expect(defaults.string(forKey: "bgColor") == "translucent")
        #expect(defaults.string(forKey: "menubarIcon") == "cursor")
        #expect(defaults.string(forKey: "settingsTab") == "credits")
    }
}

extension PreferencesTests {
    @Test func panelSizeDefaultsTo420By500() {
        defer { cleanUp() }
        #expect(Preferences(defaults: defaults).panelSize == CGSize(width: 420, height: 500))
    }

    @Test(arguments: [
        (width: 600.0, height: 500.0, expected: CGSize(width: 600, height: 500)),
        (width: 100.0, height: 100.0, expected: CGSize(width: 320, height: 240)),
        (width: 0.0, height: 800.0, expected: CGSize(width: 320, height: 800)),
    ])
    func storedPanelSizeLoadsWithAMinimumOf320By240(width: Double, height: Double, expected: CGSize) {
        defer { cleanUp() }
        defaults.set(width, forKey: "panelWidth")
        defaults.set(height, forKey: "panelHeight")
        #expect(Preferences(defaults: defaults).panelSize == expected)
    }

    @Test func panelSizeChangesPersistUnderExistingKeysAndKeepTheMinimum() {
        defer { cleanUp() }
        let preferences = Preferences(defaults: defaults)
        preferences.panelSize = CGSize(width: 500, height: 100)
        #expect(preferences.panelSize == CGSize(width: 500, height: 240))
        #expect(defaults.double(forKey: "panelWidth") == 500)
        #expect(defaults.double(forKey: "panelHeight") == 240)
    }
}
