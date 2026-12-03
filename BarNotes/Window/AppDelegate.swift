import AppKit
import KeyboardShortcuts
import OSLog
import SwiftUI

extension KeyboardShortcuts.Name {
    /// ⌥⌘B by default. Not ⌥A: that types a character in many apps.
    static let toggleBarNotes = Self("toggleBarNotes", default: .init(.b, modifiers: [.option, .command]))
}

/// Owns the menu bar icon, the panel and the global hotkey.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let appState = AppState()
    private let tipsStore = TipsStore()
    private var model: NotesModel?
    private var startupError: String?

    private var statusItem: NSStatusItem?
    private var panel: NotesPanel?
    private var lastFocusLossClose = Date.distantPast

    private static let widthKey = "panelWidth"
    private static let heightKey = "panelHeight"

    func applicationDidFinishLaunching(_ notification: Notification) {
        // The test bundle runs inside the app. Keep tests away from the user's real
        // notes, Keychain and menu bar.
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        do { model = try NotesModel.live() } catch {
            startupError = "Couldn't open your notes: \(error.localizedDescription)"
        }
        makeStatusItem()
        makePanel()
        KeyboardShortcuts.onKeyUp(for: .toggleBarNotes) { [weak self] in
            MainActor.assumeIsolated { self?.toggle() }
        }
    }

    // MARK: Status item

    private func makeStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.target = self
        item.button?.action = #selector(statusItemClicked)
        statusItem = item
        updateStatusIcon()
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateStatusIcon() }
        }
    }

    private func updateStatusIcon() {
        let icon = UserDefaults.standard.string(forKey: "menubarIcon").flatMap(MenuBarIcon.init(rawValue:)) ?? .pencil
        statusItem?.button?.image = NSImage(systemSymbolName: icon.icon, accessibilityDescription: "BarNotes")
    }

    @objc private func statusItemClicked() {
        // Clicking the icon first takes key status from the panel, which closes it.
        // Without this guard the same click would open it again.
        guard Date().timeIntervalSince(lastFocusLossClose) > 0.25 else { return }
        toggle()
    }

    // MARK: Panel

    private func makePanel() {
        let panel = NotesPanel()
        let root = PanelContent(model: model, errorMessage: startupError, appState: appState, tipsStore: tipsStore)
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

    func toggle() {
        if panel?.isVisible == true { hide() } else { show() }
    }

    private func show() {
        guard let panel else { return }
        model?.panelDidOpen()
        panel.setFrame(frameBelowStatusItem(), display: false)
        NSApp.activate()
        panel.makeKeyAndOrderFront(nil)
    }

    private func hide() {
        model?.flush()
        panel?.orderOut(nil)
    }

    /// The saved size, placed under the menu bar icon and kept on screen.
    private func frameBelowStatusItem() -> NSRect {
        let defaults = UserDefaults.standard
        let width = max(defaults.double(forKey: Self.widthKey), 320)
        let height = max(defaults.double(forKey: Self.heightKey), 240)
        let size = NSSize(width: defaults.object(forKey: Self.widthKey) == nil ? 400 : width,
                          height: defaults.object(forKey: Self.heightKey) == nil ? 350 : height)

        guard let button = statusItem?.button, let window = button.window else {
            return NSRect(origin: .zero, size: size)
        }
        let icon = window.convertToScreen(button.convert(button.bounds, to: nil))
        let visible = (window.screen ?? NSScreen.main)?.visibleFrame ?? icon
        let x = min(max(icon.midX - size.width / 2, visible.minX + 4), visible.maxX - size.width - 4)
        let y = max(icon.minY - size.height - 4, visible.minY + 4)
        return NSRect(x: x, y: y, width: size.width, height: size.height)
    }

    private func saveSize() {
        guard let size = panel?.frame.size else { return }
        UserDefaults.standard.set(size.width, forKey: Self.widthKey)
        UserDefaults.standard.set(size.height, forKey: Self.heightKey)
    }

    /// Close on focus loss unless pinned. Popovers (settings, tip jar) take key status
    /// from the panel while it is still in use, so they must not close it.
    private func panelResignedKey() {
        DispatchQueue.main.async { [weak self] in
            guard let self, let panel, panel.isVisible, model?.isPinned != true else { return }
            if let key = NSApp.keyWindow, key !== panel, key.className.contains("Popover") { return }
            if NSApp.keyWindow === panel { return }
            lastFocusLossClose = Date()
            hide()
        }
    }

    // MARK: Keys

    /// App-wide shortcuts. They are handled here, at the window, so they work whichever
    /// view has focus.
    private func handle(_ event: NSEvent) -> Bool {
        guard event.type == .keyDown, let model else { return false }
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask).subtracting([.capsLock, .numericPad, .function])

        if flags.isEmpty, event.keyCode == 53 {   // Esc
            if (panel?.firstResponder as? NSTextView)?.hasMarkedText() == true { return false }
            if model.isSearching { model.leaveSearch() } else { hide() }
            return true
        }
        guard flags == .command else { return false }
        switch event.keyCode {
        case 45: model.newNote()          // N
        case 33: model.previousNote()     // [
        case 30: model.nextNote()         // ]
        case 3: model.startSearch()       // F
        case 2: model.deleteCurrent()     // D
        case 35: model.isPinned.toggle()  // P
        case 13: hide()                   // W
        default: return false
        }
        return true
    }
}
