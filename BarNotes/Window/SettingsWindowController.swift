import AppKit
import SwiftUI

/// Owns the Settings window, which holds one SwiftUI view with a sidebar (ADR-0005, ADR-0006).
///
/// StoreKit adds its payment sheet (`NSRemoteView`) to the window's content view. That
/// view is a plain `NSView` around the SwiftUI content, because AppKit does not support
/// adding subviews to a hosting controller's view.
@MainActor
final class SettingsWindowController: NSObject, SettingsWindowPort, NSWindowDelegate {
    var onBecameKey: (() -> Void)?

    private let preferences: Preferences
    private let tipsStore: TipsStore
    private let makeEnvironment: () -> AppEnvironment
    private var window: NSWindow?

    /// - Parameter makeEnvironment: Called when the window is first made. The environment
    ///   holds the Panel session, which in turn needs this controller.
    init(preferences: Preferences, tipsStore: TipsStore, makeEnvironment: @escaping () -> AppEnvironment) {
        self.preferences = preferences
        self.tipsStore = tipsStore
        self.makeEnvironment = makeEnvironment
    }

    /// Opens the window on `tab` and brings the app forward.
    func show(_ tab: SettingsTab) {
        select(tab)
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    /// Selects `tab`, making the window if needed. The content follows Preferences, which
    /// also remembers the tab.
    func select(_ tab: SettingsTab) {
        preferences.settingsTab = tab
        if window == nil { window = makeWindow() }
        // Reopening on the Tip Jar retries a failed load; the view itself does so only
        // when the tab changes.
        if tab == .tipJar { Task { await tipsStore.loadProducts() } }
    }

    func setFloating(_ floating: Bool) {
        guard let window else { return }
        window.level = floating ? .floating : .normal
        if floating && window.isVisible { window.orderFrontRegardless() }
    }

    func windowDidBecomeKey(_ notification: Notification) {
        onBecameKey?()
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: SettingsView.size),
                              styleMask: [.titled, .closable, .fullSizeContentView],
                              backing: .buffered, defer: false)
        window.title = String(localized: "BarNotes Settings")
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        // An empty toolbar makes the title bar tall enough to centre the close button
        // on the heading, inside the sidebar.
        window.toolbar = NSToolbar()
        window.toolbarStyle = .unified
        window.contentView = makeContentView()
        window.setContentSize(SettingsView.size)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        return window
    }

    private func makeContentView() -> NSView {
        let hosting = NSHostingView(rootView: SettingsView().appEnvironment(makeEnvironment()))
        // The window's size is fixed, so the content must not resize it.
        hosting.sizingOptions = []
        // The sidebar runs up behind the close button.
        hosting.safeAreaRegions = []
        hosting.translatesAutoresizingMaskIntoConstraints = false
        let container = NSView(frame: NSRect(origin: .zero, size: SettingsView.size))
        container.addSubview(hosting)
        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: container.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        return container
    }
}
