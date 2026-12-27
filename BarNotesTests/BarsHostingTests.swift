import AppKit
import BarNotesCore
import CryptoKit
import SwiftUI
import Testing
@testable import BarNotes

/// The Bars in an offscreen window: what SwiftUI must report to `BarsVisibility`.
@MainActor
@Suite(.timeLimit(.minutes(1))) struct BarsHostingTests {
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

    /// Reports each open and close of the Panel once SwiftUI has delivered it to the views.
    private struct OpenReporter: ViewModifier {
        let session: PanelSession
        let report: (Bool) -> Void

        func body(content: Content) -> some View {
            // `initial`, because the Panel may open before the first update.
            content.onChange(of: session.isOpen, initial: true) { report($1) }
        }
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
        var isOpenInViews = false
        window = offscreenWindow(ContentView(model: model, bars: bars).appEnvironment(shared)
            .modifier(OpenReporter(session: session) { isOpenInViews = $0 }))
        defer { window?.close() }

        func fade(sourceLocation: SourceLocation = #_sourceLocation) async {
            await waitUntil(sourceLocation: sourceLocation) { clock.sleeperCount == 1 }
            clock.advance(by: .seconds(10))
            await waitUntil(sourceLocation: sourceLocation) { !bars.isVisible }
        }

        for _ in 0..<3 {
            session.open()
            await waitUntil { bars.isVisible && isOpenInViews }
            await fade()
            session.close()
            // Opening again before the views see the close would look like no change.
            await waitUntil { !isOpenInViews }
        }

        session.open()
        await waitUntil { bars.isVisible }
        await fade()
        model.previousNote()
        await waitUntil { bars.isVisible }
        await fade()

        model.startSearch()
        await waitUntil { bars.isVisible && clock.sleeperCount == 0 }
        model.leaveSearch()
        await fade()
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

    @Test func keyboardFocusCanMoveIntoAHiddenBar() async {
        var barGotFocus = false
        let window = offscreenWindow(FocusProbe { if $0 { barGotFocus = true } })
        defer { window.close() }
        // Each check tabs on once more, also past views that SwiftUI has yet to make.
        await waitUntil {
            window.recalculateKeyViewLoop()
            window.selectNextKeyView(nil)
            return barGotFocus
        }
    }
}
