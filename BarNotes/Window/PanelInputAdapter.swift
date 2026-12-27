import AppKit

/// Turns what AppKit reports about the Panel window, key events and lost key status, into
/// Panel session input. The session decides what each one does.
@MainActor
final class PanelInputAdapter {
    private let session: PanelSession
    private let keyWindow: () -> NSWindow?

    init(session: PanelSession, keyWindow: @escaping () -> NSWindow?) {
        self.session = session
        self.keyWindow = keyWindow
    }

    /// App-wide shortcuts. They are handled here, at the window, so they work whichever
    /// view has focus. Returns whether the event was consumed; if not, the views get it.
    func handle(_ event: NSEvent, in window: NSWindow) -> Bool {
        guard let input = Self.input(for: event, firstResponder: window.firstResponder) else { return false }
        return session.handle(input)
    }

    /// Reports focus loss once the key change has settled, so a Panel that only
    /// passed key status around and got it back does not count as losing focus.
    func resignedKey(_ window: NSWindow) {
        DispatchQueue.main.async { [weak self, weak window] in
            guard let self, let window, keyWindow() !== window else { return }
            session.focusLost()
        }
    }

    /// The input a key-down event means, or `nil` if it is neither Esc nor a Panel
    /// command. Commands match by character.
    static func input(for event: NSEvent, firstResponder: NSResponder?) -> PanelInput? {
        guard event.type == .keyDown else { return nil }
        if isEscape(event) {
            return .escape(isComposing: (firstResponder as? NSTextView)?.hasMarkedText() == true)
        }
        return Command.matching(event, in: .panel).map(PanelInput.command)
    }

    /// Esc with no modifiers. It is not a Command because it is not a user-assignable
    /// shortcut.
    private static func isEscape(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
        return flags.isEmpty && event.charactersIgnoringModifiers == "\u{1b}"
    }
}
