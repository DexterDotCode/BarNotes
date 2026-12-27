import AppKit
import BarNotesCore
import CryptoKit
import Foundation
@testable import BarNotes

/// The app's real object graph over an in-memory store, its own `UserDefaults` suite and
/// stand-ins for the Panel window, so tests stay away from the user's notes, Keychain
/// and menu bar.
@MainActor
final class TestApp {
    /// What the graph sees of the windows on screen.
    final class Windows {
        var panelIsVisible = false
        var key: NSWindow?
        /// Set to show and hide a real window with the Panel.
        weak var panel: NSWindow?
    }

    let windows = Windows()
    let preferences: Preferences
    let model: NotesModel
    let composition: AppComposition
    private let suiteName = "TestApp-\(UUID())"

    /// - Parameter bodies: The text of each note to start with, oldest first.
    init(bodies: [String] = []) throws {
        let defaults = UserDefaults(suiteName: suiteName)!
        preferences = Preferences(defaults: defaults)
        let store = NoteStore(container: try NoteStore.makeContainer(inMemory: true), key: SymmetricKey(size: .bits256))
        for body in bodies { _ = try store.update(id: store.create().id, body: body) }
        model = NotesModel(store: store, defaults: defaults)
        model.load()
        composition = AppComposition(model: model, appState: AppState(), preferences: preferences,
                                     tipsStore: TipsStore(shop: TipsStoreTests.FakeShop()), shop: StoreKitShop(),
                                     showWindow: { [windows] in
                                         windows.panelIsVisible = true
                                         windows.panel?.orderFrontRegardless()
                                     },
                                     hideWindow: { [windows] in
                                         windows.panelIsVisible = false
                                         windows.panel?.orderOut(nil)
                                     },
                                     keyWindow: { [windows] in windows.key })
    }

    deinit {
        UserDefaults().removePersistentDomain(forName: suiteName)
    }
}
