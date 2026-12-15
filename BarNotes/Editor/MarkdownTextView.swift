import AppKit

/// The editing surface: an `NSTextView` that routes Markdown keys to `MarkdownEditing`.
/// Everything with logic lives in `MarkdownEditing`; this class only translates events
/// and applies the resulting edits.
final class MarkdownTextView: NSTextView {
    /// Called with +1 or -1 for ⌘+ and ⌘-.
    var onFontSizeStep: ((Int) -> Void)?

    private enum Key {
        static let b: UInt16 = 11, i: UInt16 = 34
        static let digit0: UInt16 = 29, digit1: UInt16 = 18, digit2: UInt16 = 19, digit3: UInt16 = 20
        static let digit7: UInt16 = 26, digit8: UInt16 = 28, digit9: UInt16 = 25
        static let equal: UInt16 = 24, minus: UInt16 = 27
        static let returnKey: UInt16 = 36, up: UInt16 = 126, down: UInt16 = 125
    }

    private var currentEdit: TextEdit { TextEdit(text: string, selection: selectedRange()) }

    // MARK: Applying edits

    /// Replaces only the part of the text that changed, so undo steps stay small and the
    /// scroll position holds.
    func apply(_ edit: TextEdit) {
        if let change = MarkdownEditing.minimalReplacement(from: string, to: edit.text),
           shouldChangeText(in: change.range, replacementString: change.text) {
            textStorage?.replaceCharacters(in: change.range, with: change.text)
            didChangeText()
        }
        setSelectedRange(edit.selection)
    }

    // MARK: Commands

    func toggleBold() { apply(MarkdownEditing.toggleBold(currentEdit)) }
    func toggleItalic() { apply(MarkdownEditing.toggleItalic(currentEdit)) }
    func setHeading(_ level: Int) { apply(MarkdownEditing.setHeading(level, currentEdit)) }
    func toggleList(_ kind: MarkdownEditing.ListKind) { apply(MarkdownEditing.toggleList(kind, currentEdit)) }

    // MARK: Keys

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard window?.firstResponder === self else { return super.performKeyEquivalent(with: event) }
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask).subtracting([.capsLock, .numericPad, .function])
        let code = event.keyCode

        switch (flags, code) {
        case (.command, Key.b): toggleBold()
        case (.command, Key.i): toggleItalic()
        case ([.command, .option], Key.digit0): setHeading(0)
        case ([.command, .option], Key.digit1): setHeading(1)
        case ([.command, .option], Key.digit2): setHeading(2)
        case ([.command, .option], Key.digit3): setHeading(3)
        case ([.command, .shift], Key.digit8): toggleList(.bullet)
        case ([.command, .shift], Key.digit7): toggleList(.numbered)
        case ([.command, .shift], Key.digit9): toggleList(.task)
        case (.command, Key.equal), ([.command, .shift], Key.equal): onFontSizeStep?(1)
        case (.command, Key.minus): onFontSizeStep?(-1)
        case (.command, Key.returnKey): openLinkAtCaret()
        default: return super.performKeyEquivalent(with: event)
        }
        return true
    }

    override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask).subtracting([.capsLock, .numericPad, .function])
        if flags == .option, event.keyCode == Key.up || event.keyCode == Key.down {
            let edit = event.keyCode == Key.up ? MarkdownEditing.moveLinesUp(currentEdit) : MarkdownEditing.moveLinesDown(currentEdit)
            apply(edit)
            return
        }
        super.keyDown(with: event)
    }

    override func insertNewline(_ sender: Any?) {
        if let edit = MarkdownEditing.returnKey(currentEdit) { apply(edit) } else { super.insertNewline(sender) }
    }

    override func insertTab(_ sender: Any?) {
        if let edit = MarkdownEditing.indent(currentEdit) { apply(edit) } else { super.insertTab(sender) }
    }

    override func insertBacktab(_ sender: Any?) {
        if let edit = MarkdownEditing.outdent(currentEdit) { apply(edit) } else { super.insertBacktab(sender) }
    }

    /// Typing `[] ` at the start of a line becomes a task item.
    override func insertText(_ string: Any, replacementRange: NSRange) {
        super.insertText(string, replacementRange: replacementRange)
        if (string as? String) == " ", let edit = MarkdownEditing.autoConvertTask(currentEdit) { apply(edit) }
    }

    override func paste(_ sender: Any?) {
        pasteAsPlainText(sender)
    }

    // MARK: Mouse and links

    /// A click on a task's `[ ]` or `[x]` toggles it instead of placing the caret.
    override func mouseDown(with event: NSEvent) {
        let index = characterIndexForInsertion(at: convert(event.locationInWindow, from: nil))
        let click = TextEdit(text: string, selection: NSRange(location: min(index, (string as NSString).length), length: 0))
        if let box = MarkdownEditing.checkboxRange(click), (box.location...NSMaxRange(box)).contains(index),
           let toggled = MarkdownEditing.toggleTask(click) {
            apply(TextEdit(text: toggled.text, selection: selectedRange()))
            return
        }
        super.mouseDown(with: event)
    }

    private func openLinkAtCaret() {
        if let url = MarkdownEditing.link(at: currentEdit) { NSWorkspace.shared.open(url) }
    }
}
