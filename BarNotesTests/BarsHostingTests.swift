import AppKit
import BarNotesCore
import CryptoKit
import SwiftUI
import Testing
@testable import BarNotes

/// The Bars in an offscreen window: what SwiftUI must report to `BarsVisibility`.
@MainActor
@Suite struct BarsHostingTests {
    /// Counts as the key window without taking focus from the user's app.
    private final class KeyWindow: NSWindow {
        override var isKeyWindow: Bool { true }
        override var canBecomeKey: Bool { true }
    }

    private func offscreenWindow(_ root: some View) -> NSWindow {
        let window = KeyWindow(contentRect: NSRect(x: -10_000, y: -10_000, width: 450, height: 480),
                               styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: root)
        window.orderFrontRegardless()
        return window
    }

    private func expectSoon(_ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
        for _ in 0..<400 where !condition() { try await Task.sleep(for: .milliseconds(5)) }
        #expect(condition(), sourceLocation: sourceLocation)
    }

    /// The hosting view outlives each close, so every open must be reported, not only the first.
    @Test func openingThePanelAndMovingToAnotherNoteRevealTheBars() async throws {
        let suiteName = "BarsHostingTests-\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let preferences = Preferences(defaults: defaults)
        let tipsStore = TipsStore(shop: TipsStoreTests.FakeShop())
        let store = NoteStore(container: try NoteStore.makeContainer(inMemory: true), key: SymmetricKey(size: .bits256))
        _ = try store.update(id: store.create().id, body: "one")
        _ = try store.update(id: store.create().id, body: "two")
        let model = NotesModel(store: store, defaults: defaults)
        model.load()

        var window: NSWindow?
        var environment: AppEnvironment?
        let settings = SettingsWindowController(preferences: preferences, tipsStore: tipsStore) { environment! }
        let session = PanelSession(model: model, settings: settings,
                                   showWindow: { window?.orderFrontRegardless() },
                                   hideWindow: { window?.orderOut(nil) })
        let shared = AppEnvironment(appState: AppState(), preferences: preferences, tipsStore: tipsStore,
                                    shop: StoreKitShop(), session: session, showSettings: ShowSettingsAction { _ in })
        environment = shared
        let clock = FakeClock()
        let bars = BarsVisibility(clock: clock)
        window = offscreenWindow(ContentView(model: model, bars: bars).appEnvironment(shared))
        defer { window?.close() }

        func fade() async throws {
            try await expectSoon { clock.sleeperCount == 1 }
            clock.advance(by: .seconds(10))
            try await expectSoon { !bars.isVisible }
        }

        for _ in 0..<3 {
            session.open()
            try await expectSoon { bars.isVisible }
            try await fade()
            session.close()
            try await Task.sleep(for: .milliseconds(50))
        }

        session.open()
        try await expectSoon { bars.isVisible }
        try await fade()
        model.previousNote()
        try await expectSoon { bars.isVisible }
        try await fade()

        model.startSearch()
        try await expectSoon { bars.isVisible && clock.sleeperCount == 0 }
        model.leaveSearch()
        try await fade()
    }

    private struct FocusProbe: View {
        let onFocus: (Bool) -> Void
        @FocusState private var isFocused: Bool

        var body: some View {
            VStack {
                TextField("Note", text: .constant(""))
                // Takes focus even while the system's Keyboard Navigation setting is off.
                HStack { Text("Bar").focusable(interactions: .edit) }
                    .focused($isFocused)
                    .barFade(visible: false)
            }
            .onChange(of: isFocused) { onFocus($1) }
        }
    }

    @Test func keyboardFocusCanMoveIntoAHiddenBar() async throws {
        var isBarFocused = false
        let window = offscreenWindow(FocusProbe { isBarFocused = $0 })
        defer { window.close() }
        try await Task.sleep(for: .milliseconds(100))
        window.recalculateKeyViewLoop()
        for _ in 0..<5 where !isBarFocused {
            window.selectNextKeyView(nil)
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(isBarFocused)
    }
}
