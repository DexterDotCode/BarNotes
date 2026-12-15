import Foundation
import Observation

/// Owns the user's stored settings, their defaults and their allowed ranges.
///
/// Views and the app delegate read and write settings only through this type,
/// so each stored key, default and range is defined once.
@MainActor
@Observable
final class Preferences {
    static let defaultFontSize = 13.0
    static let fontSizeRange = 9.0...32.0

    private enum Key {
        static let fontSize = "fontSize"
    }

    @ObservationIgnored private let defaults: UserDefaults
    private var storedFontSize: Double

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.object(forKey: Key.fontSize) as? Double
        storedFontSize = Self.clampedFontSize(stored ?? Self.defaultFontSize)
    }

    /// Note text size in points, always within `fontSizeRange`.
    var fontSize: Double {
        get { storedFontSize }
        set {
            storedFontSize = Self.clampedFontSize(newValue)
            defaults.set(storedFontSize, forKey: Key.fontSize)
        }
    }

    /// Changes the font size by whole points, stopping at the range's limits.
    /// The Settings buttons and ⌘+ / ⌘- both use this.
    func stepFontSize(by points: Int) {
        fontSize += Double(points)
    }

    private static func clampedFontSize(_ size: Double) -> Double {
        min(max(size, fontSizeRange.lowerBound), fontSizeRange.upperBound)
    }
}
