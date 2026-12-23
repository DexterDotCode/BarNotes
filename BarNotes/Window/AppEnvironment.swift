import SwiftUI

/// The app objects every window's SwiftUI content receives. Built by the app delegate.
struct AppEnvironment {
    let appState: AppState
    let preferences: Preferences
    let tipsStore: TipsStore
    let shop: StoreKitShop
    let session: PanelSession
    let showSettings: ShowSettingsAction
}

/// Opens the Settings window on a tab. Call it like a function: `showSettings(.basic)`.
///
/// Always equal to itself: the app sets it once and never swaps it, so views reading it
/// need not update when the environment changes.
struct ShowSettingsAction: Equatable {
    let show: @MainActor (SettingsTab) -> Void

    @MainActor func callAsFunction(_ tab: SettingsTab) { show(tab) }

    static func == (lhs: Self, rhs: Self) -> Bool { true }
}

extension EnvironmentValues {
    /// Supplied by the app; does nothing by default.
    @Entry var showSettings = ShowSettingsAction(show: { _ in })
}

extension View {
    /// Gives a hosting root every app object. Each window's content goes through here.
    func appEnvironment(_ environment: AppEnvironment) -> some View {
        self.environment(environment.appState)
            .environment(environment.preferences)
            .environment(environment.tipsStore)
            .environment(environment.shop)
            .environment(environment.session)
            .environment(\.showSettings, environment.showSettings)
    }
}
