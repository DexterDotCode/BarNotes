import Foundation
import Observation

/// Input the Panel session routes: a Panel command, or Esc with whether an input method
/// is composing.
enum PanelInput: Equatable, Sendable {
    case command(Command)
    case escape(isComposing: Bool)
}

/// The Settings window as the Panel session sees it.
@MainActor
protocol SettingsWindowPort: AnyObject {
    /// Raises the window above normal windows, or returns it to the normal level.
    func setFloating(_ floating: Bool)
    /// Set by the session, called each time the window becomes key.
    var onBecameKey: (() -> Void)? { get set }
}

/// The Panel session: how the Panel opens, closes and stays pinned. It holds no AppKit
/// types. The app delegate passes in how to show and hide the window, and reports input,
/// focus loss, deactivation, quit and clicks on the menu bar icon.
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
    /// Weak, because the Settings window's content holds this session.
    @ObservationIgnored private weak var settings: (any SettingsWindowPort)?
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var lastFocusLossClose = Date.distantPast
    @ObservationIgnored private var settingsRaised = false

    init(model: NotesModel?, settings: any SettingsWindowPort,
         showWindow: @escaping () -> Void, hideWindow: @escaping () -> Void,
         now: @escaping () -> Date = Date.init) {
        self.model = model
        self.settings = settings
        self.showWindow = showWindow
        self.hideWindow = hideWindow
        self.now = now
        settings.onBecameKey = { [weak self] in self?.settingsBecameKey() }
    }

    /// While the Panel is open and pinned it floats above normal windows, so other app
    /// windows, such as Settings, must float too to appear in front of it.
    var floatsOtherWindows: Bool { isOpen && isPinned }

    /// The Settings window became key. Over a pinned Panel it is raised to float, so it
    /// appears in front; it returns to normal once the Panel is unpinned or closed.
    private func settingsBecameKey() {
        guard floatsOtherWindows else { return }
        settingsRaised = true
        settings?.setFloating(true)
    }

    private func lowerSettings() {
        guard settingsRaised else { return }
        settingsRaised = false
        settings?.setFloating(false)
    }

    /// Opens unpinned, out of search, with the cursor in the note.
    func open() {
        isPinned = false
        model?.panelDidOpen()
        isOpen = true
        showWindow()
    }

    /// Saves pending edits, discards the Search pane and hides the Panel.
    func close() {
        guard isOpen else { return }
        model?.flush()
        model?.panelDidClose()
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

    /// The Panel lost focus to another window or app. Saves, then closes it unless pinned.
    func focusLost() {
        guard isOpen else { return }
        model?.flush()
        guard !isPinned else { return }
        lastFocusLossClose = now()
        close()
    }

    /// Another app became active.
    func appDeactivated() { model?.flush() }

    /// BarNotes is about to quit.
    func appWillTerminate() { model?.flush() }

    /// Routes a key the Panel received. Returns whether it was consumed; if not, the
    /// views get it.
    func handle(_ input: PanelInput) -> Bool {
        switch input {
        case .escape(let isComposing):
            // Esc while composing with an input method belongs to the input method.
            guard !isComposing else { return false }
            if let model, model.isSearching { model.leaveSearch() } else { close() }
        case .command(.pin):
            isPinned.toggle()
        case .command(.close):
            close()
        case .command(let command):
            guard let model else { return false }
            switch command {
            case .newNote: model.newNote()
            case .previousNote: model.previousNote()
            case .nextNote: model.nextNote()
            case .search: model.startSearch()
            case .delete: model.deleteCurrent()
            default: return false
            }
        }
        return true
    }
}
