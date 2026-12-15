import Foundation
import Observation

/// The Panel session: how the Panel opens, closes and stays pinned. It holds no AppKit
/// types. The app delegate passes in how to show and hide the window, and reports focus
/// loss and clicks on the menu bar icon.
@MainActor
@Observable
final class PanelSession {
    /// How long after a focus-loss close a click on the menu bar icon is ignored.
    /// Clicking the icon takes focus from the Panel, which closes it; without this the
    /// same click would open it again.
    static let clickDebounce: TimeInterval = 0.25

    private(set) var isOpen = false
    /// Keeps the Panel open when it loses focus. Every open starts unpinned.
    var isPinned = false {
        didSet { if !isPinned { lowerSettings() } }
    }

    @ObservationIgnored private let model: NotesModel?
    @ObservationIgnored private let showWindow: () -> Void
    @ObservationIgnored private let hideWindow: () -> Void
    @ObservationIgnored private let setSettingsFloating: (Bool) -> Void
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var lastFocusLossClose = Date.distantPast
    @ObservationIgnored private var settingsRaised = false

    /// `setSettingsFloating` raises the Settings window above normal windows, or
    /// returns it to the normal level.
    init(model: NotesModel?, showWindow: @escaping () -> Void, hideWindow: @escaping () -> Void,
         setSettingsFloating: @escaping (Bool) -> Void = { _ in },
         now: @escaping () -> Date = Date.init) {
        self.model = model
        self.showWindow = showWindow
        self.hideWindow = hideWindow
        self.setSettingsFloating = setSettingsFloating
        self.now = now
    }

    /// While the Panel is open and pinned it floats above normal windows, so other app
    /// windows, such as Settings, must float too to appear in front of it.
    var floatsOtherWindows: Bool { isOpen && isPinned }

    /// The Settings window became key. Over a pinned Panel it is raised to float, so it
    /// appears in front; it returns to normal once the Panel is unpinned or closed.
    func settingsBecameKey() {
        guard floatsOtherWindows else { return }
        settingsRaised = true
        setSettingsFloating(true)
    }

    private func lowerSettings() {
        guard settingsRaised else { return }
        settingsRaised = false
        setSettingsFloating(false)
    }

    /// Opens unpinned, out of search, with the cursor in the note.
    func open() {
        isPinned = false
        model?.panelDidOpen()
        isOpen = true
        showWindow()
    }

    /// Saves pending edits and hides the Panel.
    func close() {
        guard isOpen else { return }
        model?.flush()
        isOpen = false
        lowerSettings()
        hideWindow()
    }

    /// The global hotkey: opens a closed Panel and closes an open one.
    func toggle() {
        if isOpen { close() } else { open() }
    }

    /// A click on the menu bar icon. Ignored just after a focus-loss close, since that
    /// close came from this same click.
    func iconClicked() {
        guard now().timeIntervalSince(lastFocusLossClose) > Self.clickDebounce else { return }
        toggle()
    }

    /// The Panel lost focus to another window or app. Closes it unless pinned.
    func focusLost() {
        guard isOpen, !isPinned else { return }
        lastFocusLossClose = now()
        close()
    }
}
