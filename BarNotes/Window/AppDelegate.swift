import AppKit
import KeyboardShortcuts
import OSLog
import SwiftUI

extension KeyboardShortcuts.Name {
    /// ⌥⌘B by default. Not ⌥A: that types a character in many apps.
    static let toggleBarNotes = Self("toggleBarNotes", initial: .init(.b, modifiers: [.option, .command]))
}

/// Owns the menu bar icon and the global hotkey, and wires the Panel window to its
/// `PanelSession`, which decides when it opens and closes.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let appState = AppState()
    let tipsStore = TipsStore()
    let preferences = Preferences()
    private var model: NotesModel?
    private var startupError: String?

    private var statusItem: NSStatusItem?
    private var panel: NotesPanel?
    private var session: PanelSession?
    /// The Settings scene's window, reported by `WindowReader` once Settings opens.
    weak var settingsWindow: NSWindow?
    /// The Tip Jar window, made the first time it opens and reused after.
    private var tipJarWindow: TipJarWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // The test bundle runs inside the app. Keep tests away from the user's real
        // notes, Keychain and menu bar.
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        #if DIRECT_DISTRIBUTION
        _ = AppUpdater.shared
        #endif
        openNotes()
        makeStatusItem()
        makePanel()
        registerHotkey()
    }

    // MARK: Notes

    /// Opens the notes model, or records why it couldn't for the Panel to show.
    private func openNotes() {
        do { model = try NotesModel.live() } catch {
            startupError = "Couldn't open your notes: \(error.localizedDescription)"
        }
    }

    // MARK: Status item

    private func makeStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(statusItemClicked)
        statusItem = item
        updateStatusIcon()
    }

    /// Shows the chosen menu bar icon, then updates again only when that preference changes.
    private func updateStatusIcon() {
        let icon = withObservationTracking {
            preferences.menuBarIcon
        } onChange: { [weak self] in
            Task { @MainActor in self?.updateStatusIcon() }
        }
        statusItem?.button?.image = NSImage(systemSymbolName: icon.icon, accessibilityDescription: "BarNotes")
    }

    @objc private func statusItemClicked() {
        session?.iconClicked()
    }

    // MARK: Panel

    private func makePanel() {
        let panel = NotesPanel()
        let session = PanelSession(model: model,
                                   showWindow: { [weak self] in self?.showPanel() },
                                   hideWindow: { [weak self] in self?.panel?.orderOut(nil) },
                                   setSettingsFloating: { [weak self] in self?.setSettingsFloating($0) })
        self.session = session
        let root = PanelContent(model: model, errorMessage: startupError, session: session,
                                appState: appState, tipsStore: tipsStore, preferences: preferences,
                                openTipJar: { [weak self] in self?.showTipJar() })
        let hosting = NSHostingView(rootView: root)
        hosting.sizingOptions = []
        panel.contentView = NSView.panelBackground(hosting: hosting)
        panel.onKeyEvent = { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) ?? false }
        }
        self.panel = panel

        let center = NotificationCenter.default
        center.addObserver(forName: NSWindow.didResignKeyNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.panelResignedKey() }
        }
        center.addObserver(forName: NSWindow.didEndLiveResizeNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.saveSize() }
        }
        center.addObserver(forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main) { [weak self] note in
            let window = note.object as? NSWindow
            MainActor.assumeIsolated { self?.windowBecameKey(window) }
        }
    }

    private func showPanel() {
        guard let panel else { return }
        panel.setFrame(frameBelowStatusItem(), display: false)
        NSApp.activate()
        panel.makeKeyAndOrderFront(nil)
    }

    /// The saved size, placed under the menu bar icon and kept on screen. The saved size
    /// is left as it is when the Panel has to shrink to fit.
    private func frameBelowStatusItem() -> NSRect {
        let size = preferences.panelSize
        guard let button = statusItem?.button, let window = button.window else {
            return NSRect(origin: .zero, size: size)
        }
        let icon = window.convertToScreen(button.convert(button.bounds, to: nil))
        let visible = (window.screen ?? NSScreen.main)?.visibleFrame ?? icon
        return PanelPlacement.frame(icon: icon, visibleFrame: visible, size: size)
    }

    private func saveSize() {
        guard let size = panel?.frame.size else { return }
        preferences.panelSize = size
    }

    /// Reports focus loss once the key change has settled, so a Panel that only
    /// passed key status around and got it back does not count as losing focus.
    private func panelResignedKey() {
        DispatchQueue.main.async { [weak self] in
            guard let self, NSApp.keyWindow !== panel else { return }
            session?.focusLost()
        }
    }

    /// Settings or the Tip Jar becoming key is reported to the session, which raises it
    /// over a pinned Panel. Other windows are left alone.
    private func windowBecameKey(_ window: NSWindow?) {
        guard let window, window === settingsWindow || window === tipJarWindow else { return }
        session?.settingsBecameKey()
    }

    /// Raises or lowers Settings and the Tip Jar together, as one group of side windows.
    private func setSettingsFloating(_ floating: Bool) {
        for window in [settingsWindow, tipJarWindow].compactMap({ $0 }) {
            window.level = floating ? .floating : .normal
            if floating && window.isVisible { window.orderFrontRegardless() }
        }
    }

    // MARK: Tip Jar

    /// Shows the Tip Jar window, making it on first use.
    func showTipJar() {
        let window = tipJarWindow ?? TipJarWindow(store: tipsStore)
        tipJarWindow = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    // MARK: Hotkey

    private func registerHotkey() {
        KeyboardShortcuts.onKeyUp(for: .toggleBarNotes) { [weak self] in
            // Keep the explicit Void. Inferring an optional result pushed type-checking
            // of the launch path over 50 ms.
            MainActor.assumeIsolated { () -> Void in self?.hotkeyPressed() }
        }
    }

    private func hotkeyPressed() {
        session?.toggle()
    }

    // MARK: Keys

    /// App-wide shortcuts. They are handled here, at the window, so they work whichever
    /// view has focus. Commands match by character.
    private func handle(_ event: NSEvent) -> Bool {
        guard event.type == .keyDown, let model, let session else { return false }
        if isEscape(event) {
            // Esc while composing with an input method belongs to the input method.
            if (panel?.firstResponder as? NSTextView)?.hasMarkedText() == true { return false }
            if model.isSearching { model.leaveSearch() } else { session.close() }
            return true
        }
        guard let command = Command.matching(event, in: .panel) else { return false }
        switch command {
        case .newNote: model.newNote()
        case .previousNote: model.previousNote()
        case .nextNote: model.nextNote()
        case .search: model.startSearch()
        case .delete: model.deleteCurrent()
        case .pin: session.isPinned.toggle()
        case .close: session.close()
        default: return false
        }
        return true
    }

    /// Esc with no modifiers. It is not a Command because it is not a user-assignable
    /// shortcut.
    private func isEscape(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        return flags.isEmpty && event.charactersIgnoringModifiers == "\u{1b}"
    }
}

/// Reports the window a SwiftUI view is in, once it is placed in one. Used to find the
/// Settings scene's window without relying on its identifier.
struct WindowReader: NSViewRepresentable {
    let onWindow: (NSWindow) -> Void

    func makeNSView(context: Context) -> NSView { ReportingView(onWindow: onWindow) }
    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class ReportingView: NSView {
        let onWindow: (NSWindow) -> Void

        init(onWindow: @escaping (NSWindow) -> Void) {
            self.onWindow = onWindow
            super.init(frame: .zero)
        }

        required init?(coder: NSCoder) { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window { onWindow(window) }
        }
    }
}
