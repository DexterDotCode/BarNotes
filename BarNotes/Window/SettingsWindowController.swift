import AppKit
import SwiftUI

/// Owns the Settings window: native toolbar tabs, each holding SwiftUI content (ADR-0005).
///
/// StoreKit adds its payment sheet (`NSRemoteView`) to the tab's view. That view is a
/// plain `NSView` around the SwiftUI content, because AppKit does not support adding
/// subviews to a hosting controller's view.
@MainActor
final class SettingsWindowController: NSObject, SettingsWindowPort, NSWindowDelegate {
    var onBecameKey: (() -> Void)?

    private let preferences: Preferences
    private let tipsStore: TipsStore
    private let makeEnvironment: () -> AppEnvironment
    private var window: NSWindow?
    private var tabs: SettingsTabViewController?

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

    /// Selects `tab`, making the window if needed, and records it in Preferences.
    func select(_ tab: SettingsTab) {
        // Recorded before the window is made, which shows the remembered tab first.
        preferences.settingsTab = tab
        let tabs = tabs ?? makeWindow()
        tabs.selectedTabViewItemIndex = SettingsTab.allCases.firstIndex(of: tab) ?? 0
        tabDidChange(to: tab)
    }

    func setFloating(_ floating: Bool) {
        guard let window else { return }
        window.level = floating ? .floating : .normal
        if floating && window.isVisible { window.orderFrontRegardless() }
    }

    func windowDidBecomeKey(_ notification: Notification) {
        onBecameKey?()
    }

    private func tabDidChange(to tab: SettingsTab) {
        preferences.settingsTab = tab
        // Each visit to the Tip Jar retries a failed load.
        if tab == .tipJar { Task { await tipsStore.loadProducts() } }
    }

    private func makeWindow() -> SettingsTabViewController {
        let environment = makeEnvironment()
        let tabs = SettingsTabViewController()
        tabs.tabStyle = .toolbar
        for tab in SettingsTab.allCases {
            let content = TabContentViewController(SettingsTabContent(tab: tab).appEnvironment(environment))
            content.title = tab.title
            let item = NSTabViewItem(viewController: content)
            item.label = tab.title
            item.image = NSImage(systemSymbolName: tab.icon, accessibilityDescription: tab.title)
            tabs.addTabViewItem(item)
        }
        let window = NSWindow(contentViewController: tabs)
        window.styleMask = [.titled, .closable]
        window.toolbarStyle = .preference
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        self.window = window
        self.tabs = tabs
        // Set last: adding the first item selects it, which must not overwrite the
        // remembered tab.
        tabs.onSelect = { [weak self] index in self?.tabDidChange(to: SettingsTab.allCases[index]) }
        return tabs
    }
}

/// Reports the tab the user picks in the toolbar.
private final class SettingsTabViewController: NSTabViewController {
    var onSelect: ((Int) -> Void)?

    override func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        super.tabView(tabView, didSelect: tabViewItem)
        guard let tabViewItem else { return }
        onSelect?(tabView.indexOfTabViewItem(tabViewItem))
    }
}

/// A plain view around SwiftUI content.
private final class TabContentViewController<Content: View>: NSViewController {
    private let content: Content

    init(_ content: Content) {
        self.content = content
        super.init(nibName: nil, bundle: nil)
        preferredContentSize = SettingsTabContent.size
    }

    required init?(coder: NSCoder) { nil }

    override func loadView() {
        let hosting = NSHostingView(rootView: content)
        hosting.translatesAutoresizingMaskIntoConstraints = false
        let container = NSView(frame: NSRect(origin: .zero, size: SettingsTabContent.size))
        container.addSubview(hosting)
        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: container.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        view = container
    }
}
