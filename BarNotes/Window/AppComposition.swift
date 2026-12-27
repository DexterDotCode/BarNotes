import AppKit

/// Builds the app's object graph: the Settings window controller, the Panel session, the
/// environment every window's content receives and the Panel's input adapter. The app
/// delegate and the tests both build it here, so tests check the wiring the app runs.
///
/// It touches no window, menu bar icon or store of its own. The caller passes in the
/// notes and how to show and hide the Panel, and keeps this object alive: only it holds
/// the Settings window controller strongly.
@MainActor
final class AppComposition {
    private let model: NotesModel?
    private let appState: AppState
    private let preferences: Preferences
    private let tipsStore: TipsStore
    private let shop: StoreKitShop
    private let showWindow: () -> Void
    private let hideWindow: () -> Void
    private let keyWindow: () -> NSWindow?

    /// - Parameters:
    ///   - model: The notes, or `nil` if they could not be opened.
    ///   - showWindow: Shows the Panel and makes it key.
    ///   - hideWindow: Hides the Panel.
    ///   - keyWindow: The app's key window now, or `nil` if it has none.
    init(model: NotesModel?, appState: AppState, preferences: Preferences,
         tipsStore: TipsStore, shop: StoreKitShop,
         showWindow: @escaping () -> Void, hideWindow: @escaping () -> Void,
         keyWindow: @escaping () -> NSWindow? = { NSApp.keyWindow }) {
        self.model = model
        self.appState = appState
        self.preferences = preferences
        self.tipsStore = tipsStore
        self.shop = shop
        self.showWindow = showWindow
        self.hideWindow = hideWindow
        self.keyWindow = keyWindow
    }

    // Lazy, because the graph is circular: Settings content needs the environment, which
    // holds the session, which needs the Settings controller.

    private(set) lazy var settings: SettingsWindowController = .init(
        preferences: preferences, tipsStore: tipsStore) { [unowned self] in environment }

    private(set) lazy var session: PanelSession = .init(
        model: model, settings: settings, showWindow: showWindow, hideWindow: hideWindow)

    private(set) lazy var environment: AppEnvironment = .init(
        appState: appState, preferences: preferences, tipsStore: tipsStore, shop: shop, session: session,
        showSettings: ShowSettingsAction { [weak settings] in settings?.show($0) })

    private(set) lazy var panelInput: PanelInputAdapter = .init(session: session, keyWindow: keyWindow)
}
