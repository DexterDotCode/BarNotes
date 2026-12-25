import Foundation
import Observation

/// Owns the user's stored settings, their defaults and their allowed ranges.
///
/// Views and the app delegate read and write settings only through this type,
/// so each stored key, default and range is defined once.
@MainActor
@Observable
final class Preferences {
    static let defaultFontSize = 15.0
    static let fontSizeRange = 9.0...32.0
    static let defaultPanelSize = CGSize(width: 420, height: 500)
    static let minimumPanelSize = CGSize(width: 320, height: 240)

    private enum Key {
        static let fontSize = "fontSize"
        static let fontDesign = "fontDesign"
        // "bgColor" and "menubarIcon" are the keys earlier versions stored. They keep
        // those names on purpose so existing users' choices still load.
        static let theme = "bgColor"
        static let menuBarIcon = "menubarIcon"
        static let settingsTab = "settingsTab"
        static let panelWidth = "panelWidth"
        static let panelHeight = "panelHeight"
    }

    @ObservationIgnored private let defaults: UserDefaults
    private var storedFontSize: Double

    /// Note typeface. Unknown stored values fall back to the system design.
    var fontDesign: FontDesign {
        didSet { defaults.set(fontDesign.rawValue, forKey: Key.fontDesign) }
    }

    /// Paper colour of the Panel.
    var theme: ThemeColors {
        didSet { defaults.set(theme.rawValue, forKey: Key.theme) }
    }

    /// Symbol shown in the menu bar. Unknown stored values fall back to the pencil.
    var menuBarIcon: MenuBarIcon {
        didSet { defaults.set(menuBarIcon.rawValue, forKey: Key.menuBarIcon) }
    }

    /// The Settings tab shown last, so Settings reopens where the user left it.
    var settingsTab: SettingsTab {
        didSet { defaults.set(settingsTab.rawValue, forKey: Key.settingsTab) }
    }

    /// The Panel's last resized size, never below `minimumPanelSize`.
    var panelSize: CGSize {
        get { storedPanelSize }
        set {
            storedPanelSize = Self.clampedPanelSize(newValue)
            defaults.set(Double(storedPanelSize.width), forKey: Key.panelWidth)
            defaults.set(Double(storedPanelSize.height), forKey: Key.panelHeight)
        }
    }
    private var storedPanelSize: CGSize

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.object(forKey: Key.fontSize) as? Double
        storedFontSize = Self.clampedFontSize(stored ?? Self.defaultFontSize)
        fontDesign = Self.stored(Key.fontDesign, in: defaults) ?? .system
        theme = defaults.string(forKey: Key.theme).flatMap(ThemeColors.init(stored:)) ?? .sky
        menuBarIcon = Self.stored(Key.menuBarIcon, in: defaults) ?? .pencil
        settingsTab = Self.stored(Key.settingsTab, in: defaults) ?? .basic
        let width = defaults.object(forKey: Key.panelWidth) as? Double
        let height = defaults.object(forKey: Key.panelHeight) as? Double
        storedPanelSize = Self.clampedPanelSize(CGSize(width: width ?? Self.defaultPanelSize.width,
                                                       height: height ?? Self.defaultPanelSize.height))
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
    /// A fractional stored size steps to the next whole point in that direction.
    func stepFontSize(by points: Int) {
        let whole = points > 0 ? fontSize.rounded(.down) : fontSize.rounded(.up)
        fontSize = whole + Double(points)
    }

    /// The stored raw value for `key`, or nil when it is missing or unknown.
    private static func stored<Value: RawRepresentable<String>>(_ key: String, in defaults: UserDefaults) -> Value? {
        guard let raw = defaults.string(forKey: key) else { return nil }
        return Value(rawValue: raw)
    }

    private static func clampedPanelSize(_ size: CGSize) -> CGSize {
        CGSize(width: max(size.width, minimumPanelSize.width), height: max(size.height, minimumPanelSize.height))
    }

    private static func clampedFontSize(_ size: Double) -> Double {
        min(max(size, fontSizeRange.lowerBound), fontSizeRange.upperBound)
    }
}
