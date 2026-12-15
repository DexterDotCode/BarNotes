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

    @Test func fontSizeDefaultsTo13() {
        defer { cleanUp() }
        #expect(Preferences(defaults: defaults).fontSize == 13)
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
        #expect(defaults.double(forKey: "fontSize") == 14)
        #expect(Preferences(defaults: defaults).fontSize == 14)
    }
}
