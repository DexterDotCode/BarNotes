import AppKit
import BarNotesCore
import CryptoKit
import SwiftUI
import Testing
@testable import BarNotes

/// App-hosted checks of the SwiftUI content inside AppKit windows.
@MainActor
@Suite struct HostingRootTests {
    final class Note {
        var text = ""
        var id = UUID()
    }

    private func offscreenWindow(_ view: NSView) -> NSWindow {
        let window = NSWindow(contentRect: NSRect(x: -10_000, y: -10_000, width: 450, height: 480),
                              styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view
        view.layoutSubtreeIfNeeded()
        return window
    }

    private func textView(in view: NSView) -> MarkdownTextView? {
        (view as? MarkdownTextView) ?? view.subviews.lazy.compactMap { textView(in: $0) }.first
    }

    private func wait(until condition: () -> Bool) async throws {
        for _ in 0..<200 where !condition() { try await Task.sleep(for: .milliseconds(5)) }
    }

    private func editor(_ note: Note) -> MarkdownEditor {
        MarkdownEditor(text: Binding(get: { note.text }, set: { note.text = $0 }), noteID: note.id,
                       fontSize: 13, fontDesign: .system, textColor: .primary)
    }

    @Test func typingKeepsUndoAndAnotherNoteWithTheSameTextClearsIt() async throws {
        let note = Note()
        let hosting = NSHostingView(rootView: editor(note))
        let window = offscreenWindow(hosting)
        defer { window.close() }
        try await wait { textView(in: hosting) != nil }
        let textView = try #require(textView(in: hosting))

        textView.insertText("same", replacementRange: textView.selectedRange())
        hosting.rootView = editor(note)
        hosting.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(50))
        let undo = try #require(textView.undoManager)
        #expect(note.text == "same")
        #expect(undo.canUndo)

        note.id = UUID()
        hosting.rootView = editor(note)
        hosting.layoutSubtreeIfNeeded()
        try await wait { !undo.canUndo }
        #expect(!undo.canUndo)
        #expect(textView.string == "same")
    }

    /// Search replaces the editor with a new one, which must not inherit undo.
    @Test func aNewEditorStartsWithNoUndoHistory() async throws {
        let note = Note()
        let first = NSHostingView(rootView: editor(note))
        let window = offscreenWindow(first)
        defer { window.close() }
        try await wait { textView(in: first) != nil }
        let old = try #require(textView(in: first))
        old.insertText("typed", replacementRange: old.selectedRange())

        note.id = UUID()
        let second = NSHostingView(rootView: editor(note))
        window.contentView = second
        second.layoutSubtreeIfNeeded()
        try await wait { textView(in: second) != nil }
        #expect(try #require(textView(in: second)).undoManager?.canUndo == false)
    }

    /// A missing environment object crashes the view that reads it, so building every
    /// root is the test.
    @Test func everyHostingRootBuildsWithTheSharedEnvironment() async throws {
        let suiteName = "HostingRootTests-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let preferences = Preferences(defaults: defaults)
        let shop = StoreKitShop()
        let tipsStore = TipsStore(shop: TipsStoreTests.FakeShop())
        let model = NotesModel(store: NoteStore(container: try NoteStore.makeContainer(inMemory: true),
                                                key: SymmetricKey(size: .bits256)), defaults: defaults)
        model.load()
        var environment: AppEnvironment?
        let settings = SettingsWindowController(preferences: preferences, tipsStore: tipsStore) { environment! }
        let session = PanelSession(model: model, settings: settings, showWindow: {}, hideWindow: {})
        let shared = AppEnvironment(appState: AppState(), preferences: preferences, tipsStore: tipsStore,
                                    shop: shop, session: session, showSettings: ShowSettingsAction { _ in })
        environment = shared

        var roots = [AnyView(PanelContent(model: model, errorMessage: nil, environment: shared))]
        roots.append(AnyView(SettingsView().appEnvironment(shared)))
        roots += SettingsTab.allCases.map { AnyView(SettingsTabContent(tab: $0).appEnvironment(shared)) }
        for root in roots {
            let window = offscreenWindow(NSHostingView(rootView: root))
            try await Task.sleep(for: .milliseconds(20))
            window.close()
        }
    }

    /// The views must not keep the Search pane's decrypted notes alive behind a hidden Panel.
    @Test func closingThePanelReleasesTheSearchPaneFromItsViews() async throws {
        let suiteName = "HostingRootTests-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let preferences = Preferences(defaults: defaults)
        let tipsStore = TipsStore(shop: TipsStoreTests.FakeShop())
        let model = NotesModel(store: NoteStore(container: try NoteStore.makeContainer(inMemory: true),
                                                key: SymmetricKey(size: .bits256)), defaults: defaults)
        model.load()
        model.setBody("secret")
        var environment: AppEnvironment?
        var window: NSWindow?
        let settings = SettingsWindowController(preferences: preferences, tipsStore: tipsStore) { environment! }
        let session = PanelSession(model: model, settings: settings,
                                   showWindow: { window?.orderFrontRegardless() },
                                   hideWindow: { window?.orderOut(nil) })
        let shared = AppEnvironment(appState: AppState(), preferences: preferences, tipsStore: tipsStore,
                                    shop: StoreKitShop(), session: session, showSettings: ShowSettingsAction { _ in })
        environment = shared
        let hosting = NSHostingView(rootView: PanelContent(model: model, errorMessage: nil, environment: shared))
        window = offscreenWindow(hosting)
        defer { window?.close() }

        session.open()
        model.startSearch()
        weak let search = model.search
        try await wait { textView(in: hosting) == nil }
        #expect(textView(in: hosting) == nil)
        #expect(search != nil)

        session.close()
        try await wait { search == nil }
        #expect(search == nil)
    }

    @Test func openingSettingsOnATabRecordsThatTab() throws {
        let suiteName = "HostingRootTests-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let preferences = Preferences(defaults: defaults)
        let tipsStore = TipsStore(shop: TipsStoreTests.FakeShop())
        var environment: AppEnvironment?
        let settings = SettingsWindowController(preferences: preferences, tipsStore: tipsStore) { environment! }
        let session = PanelSession(model: nil, settings: settings, showWindow: {}, hideWindow: {})
        environment = AppEnvironment(appState: AppState(), preferences: preferences, tipsStore: tipsStore,
                                     shop: StoreKitShop(), session: session,
                                     showSettings: ShowSettingsAction { _ in })

        settings.select(.about)
        #expect(preferences.settingsTab == .about)
        settings.select(.shortcuts)
        #expect(preferences.settingsTab == .shortcuts)
    }
}
