import AppKit
import Testing
@testable import BarNotes

/// Key events and lost key status reaching the Panel session through the app's wiring.
@MainActor
@Suite(.timeLimit(.minutes(1))) struct PanelInputAdapterTests {
    let app: TestApp
    let panel = NotesPanel()
    var session: PanelSession { app.composition.session }
    var adapter: PanelInputAdapter { app.composition.panelInput }

    init() throws {
        app = try TestApp()
        app.windows.key = panel
        app.composition.session.open()
    }

    private func key(_ characters: String, _ modifiers: NSEvent.ModifierFlags = [],
                     type: NSEvent.EventType = .keyDown) -> NSEvent {
        NSEvent.keyEvent(with: type, location: .zero, modifierFlags: modifiers,
                         timestamp: 0, windowNumber: 0, context: nil,
                         characters: characters, charactersIgnoringModifiers: characters,
                         isARepeat: false, keyCode: 0)!
    }

    /// Gives the Panel a focused text view.
    private func focusedTextView() -> NSTextView {
        let textView = NSTextView(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        panel.contentView = textView
        panel.makeFirstResponder(textView)
        return textView
    }

    // MARK: Keys

    @Test func escapeClosesThePanel() {
        #expect(adapter.handle(key("\u{1b}"), in: panel))
        #expect(!app.windows.panelIsVisible)
    }

    @Test(arguments: [NSEvent.ModifierFlags.command, .option, .control, .shift])
    func escapeWithAModifierIsLeftToTheViews(modifier: NSEvent.ModifierFlags) {
        #expect(!adapter.handle(key("\u{1b}", modifier), in: panel))
        #expect(session.isOpen)
    }

    @Test func escapeWithCapsLockIsStillEscape() {
        #expect(PanelInputAdapter.input(for: key("\u{1b}", .capsLock), firstResponder: nil)
            == .escape(isComposing: false))
    }

    @Test func escapeWhileComposingIsLeftToTheInputMethod() {
        let textView = focusedTextView()
        textView.setMarkedText("に", selectedRange: NSRange(location: 1, length: 0),
                               replacementRange: NSRange(location: NSNotFound, length: 0))
        #expect(!adapter.handle(key("\u{1b}"), in: panel))
        #expect(session.isOpen)

        textView.unmarkText()
        #expect(adapter.handle(key("\u{1b}"), in: panel))
        #expect(!session.isOpen)
    }

    @Test(arguments: Command.allCases.filter { $0.scope == .panel })
    func panelCommandsBecomeCommandInput(command: Command) {
        let event = key(String(command.key), command.modifiers)
        #expect(PanelInputAdapter.input(for: event, firstResponder: nil) == .command(command))
    }

    @Test func aPanelCommandReachesTheSession() {
        #expect(adapter.handle(key("p", .command), in: panel))
        #expect(session.isPinned)
    }

    @Test func otherKeysAreLeftToTheViews() {
        #expect(!adapter.handle(key("a"), in: panel))
        #expect(!adapter.handle(key("b", .command), in: panel))   // Bold, an editor command
        #expect(!adapter.handle(key("\u{1b}", type: .keyUp), in: panel))
        #expect(session.isOpen)
    }

    // MARK: Focus loss

    /// Lets work already queued on the main queue run.
    private func settle() async {
        await withCheckedContinuation { done in DispatchQueue.main.async { done.resume() } }
    }

    @Test func losingKeyToAnotherWindowClosesThePanel() async {
        app.windows.key = NSWindow()
        adapter.resignedKey(panel)
        #expect(session.isOpen, "Focus loss waits until the key change has settled")
        await settle()
        #expect(!session.isOpen)
    }

    @Test func losingKeyToAnotherAppClosesThePanel() async {
        app.windows.key = nil
        adapter.resignedKey(panel)
        await settle()
        #expect(!session.isOpen)
    }

    @Test func gettingKeyBackBeforeItSettlesIsNotFocusLoss() async {
        app.windows.key = nil
        adapter.resignedKey(panel)
        app.windows.key = panel
        await settle()
        #expect(session.isOpen)
    }
}
