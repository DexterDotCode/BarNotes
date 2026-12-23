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
    private let appState = AppState()
    private let shop = StoreKitShop()
    private lazy var tipsStore = TipsStore(shop: shop)
    private let preferences = Preferences()
    private var model: NotesModel?
    private var startupError: String?

    private var statusItem: NSStatusItem?
    private var panel: NotesPanel?
    private var session: PanelSession?
    private var settingsController: SettingsWindowController?
    private var environment: AppEnvironment?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // The test bundle runs inside the app. Keep tests away from the user's real
        // notes, Keychain and menu bar.
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        #if DIRECT_DISTRIBUTION
        _ = AppUpdater.shared
        #endif
        tipsStore.start()
        openNotes()
        makeStatusItem()
        makePanel()
        registerHotkey()
    }

    func applicationDidResignActive(_ notification: Notification) {
        session?.appDeactivated()
    }

    func applicationWillTerminate(_ notification: Notification) {
        session?.appWillTerminate()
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
        let (session, environment) = makeSession()
        let root = PanelContent(model: model, errorMessage: startupError, environment: environment)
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
    }

    /// Makes the Settings window controller, the Panel session and the environment
    /// every window's content receives.
    private func makeSession() -> (PanelSession, AppEnvironment) {
        let settings = SettingsWindowController(preferences: preferences, tipsStore: tipsStore) { [unowned self] in
            // Set below, before anything can show Settings.
            environment!
        }
        let session = PanelSession(model: model, settings: settings,
                                   showWindow: { [weak self] in self?.showPanel() },
                                   hideWindow: { [weak self] in self?.panel?.orderOut(nil) })
        let environment = AppEnvironment(appState: appState, preferences: preferences,
                                         tipsStore: tipsStore, shop: shop, session: session,
                                         showSettings: ShowSettingsAction { [weak settings] in settings?.show($0) })
        settingsController = settings
        self.session = session
        self.environment = environment
        return (session, environment)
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
    /// view has focus. This only turns the event into a `PanelInput`; the Panel session
    /// routes it. Commands match by character.
    private func handle(_ event: NSEvent) -> Bool {
        guard event.type == .keyDown, let session else { return false }
        if isEscape(event) {
            let isComposing = (panel?.firstResponder as? NSTextView)?.hasMarkedText() == true
            return session.handle(.escape(isComposing: isComposing))
        }
        guard let command = Command.matching(event, in: .panel) else { return false }
        return session.handle(.command(command))
    }

    /// Esc with no modifiers. It is not a Command because it is not a user-assignable
    /// shortcut.
    private func isEscape(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        return flags.isEmpty && event.charactersIgnoringModifiers == "\u{1b}"
    }
}
