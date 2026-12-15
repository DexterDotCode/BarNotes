import AppKit

/// The editing surface: an `NSTextView` that routes Markdown keys to `MarkdownEditing`.
/// Everything with logic lives in `MarkdownEditing`; this class only translates events
/// and applies the resulting edits.
final class MarkdownTextView: NSTextView {
    /// Called with +1 or -1 for ⌘+ and ⌘-.
    var onFontSizeStep: ((Int) -> Void)?

    private var currentEdit: TextEdit { TextEdit(text: string, selection: selectedRange()) }

    // MARK: Applying edits

    /// Replaces only the part of the text that changed, so undo steps stay small and the
    /// scroll position holds.
    func apply(_ edit: TextEdit) {
        let old = string as NSString
        let new = edit.text as NSString
        var prefix = 0
        let limit = min(old.length, new.length)
        while prefix < limit, old.character(at: prefix) == new.character(at: prefix) { prefix += 1 }
        var suffix = 0
        while suffix < limit - prefix, old.character(at: old.length - 1 - suffix) == new.character(at: new.length - 1 - suffix) { suffix += 1 }

        let oldRange = NSRange(location: prefix, length: old.length - prefix - suffix)
        let replacement = new.substring(with: NSRange(location: prefix, length: new.length - prefix - suffix))
        if oldRange.length > 0 || !replacement.isEmpty, shouldChangeText(in: oldRange, replacementString: replacement) {
            textStorage?.replaceCharacters(in: oldRange, with: replacement)
            didChangeText()
        }
        setSelectedRange(edit.selection)
    }

    // MARK: Commands

    /// Performs an editor command. Shortcuts and the Format bar both come here, so an
    /// edit is the same however the user triggers it. Panel commands are ignored.
    func perform(_ command: Command) {
        switch command {
        case .bold: apply(MarkdownEditing.toggleBold(currentEdit))
        case .italic: apply(MarkdownEditing.toggleItalic(currentEdit))
        case .heading1: apply(MarkdownEditing.setHeading(1, currentEdit))
        case .heading2: apply(MarkdownEditing.setHeading(2, currentEdit))
        case .heading3: apply(MarkdownEditing.setHeading(3, currentEdit))
        case .body: apply(MarkdownEditing.setHeading(0, currentEdit))
        case .bulletedList: apply(MarkdownEditing.toggleList(.bullet, currentEdit))
        case .numberedList: apply(MarkdownEditing.toggleList(.numbered, currentEdit))
        case .taskList: apply(MarkdownEditing.toggleList(.task, currentEdit))
        case .textSizeUp: onFontSizeStep?(1)
        case .textSizeDown: onFontSizeStep?(-1)
        case .openLink: openLinkAtCaret()
        case .moveLineUp: apply(MarkdownEditing.moveLinesUp(currentEdit))
        case .moveLineDown: apply(MarkdownEditing.moveLinesDown(currentEdit))
        case .newNote, .previousNote, .nextNote, .search, .delete, .pin, .close, .dismiss: break
        }
    }

    // MARK: Keys

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard window?.firstResponder === self, let command = Command.matching(event, in: .editor) else {
            return super.performKeyEquivalent(with: event)
        }
        perform(command)
        return true
    }

    /// Keys without ⌘, such as ⌥↑, never reach `performKeyEquivalent`.
    override func keyDown(with event: NSEvent) {
        if let command = Command.matching(event, in: .editor) { perform(command) } else { super.keyDown(with: event) }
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
        guard (string as? String) == " " else { return }
        let ns = self.string as NSString
        let caret = selectedRange().location
        let line = ns.lineRange(for: NSRange(location: caret, length: 0))
        let text = ns.substring(with: NSRange(location: line.location, length: caret - line.location))
        if text.trimmingCharacters(in: .whitespaces) == "[]" {
            let indent = text.prefix(while: { $0 == " " }).count
            let range = NSRange(location: line.location + indent, length: caret - line.location - indent)
            if shouldChangeText(in: range, replacementString: "- [ ] ") {
                textStorage?.replaceCharacters(in: range, with: "- [ ] ")
                didChangeText()
            }
        }
    }

    override func paste(_ sender: Any?) {
        pasteAsPlainText(sender)
    }

    // MARK: Mouse and links

    /// A click on a task's `[ ]` or `[x]` toggles it instead of placing the caret.
    override func mouseDown(with event: NSEvent) {
        let index = characterIndexForInsertion(at: convert(event.locationInWindow, from: nil))
        let ns = string as NSString
        let lineRange = ns.lineRange(for: NSRange(location: min(index, ns.length), length: 0))
        let line = MarkdownLine(ns.substring(with: lineRange).trimmingCharacters(in: .newlines))
        let box = lineRange.location + line.indent + 2   // the `[` of `- [ ]`
        if case .task = line.block, (box...box + 3).contains(index),
           let toggled = MarkdownEditing.toggleTask(TextEdit(text: string, selection: NSRange(location: lineRange.location, length: 0))) {
            apply(TextEdit(text: toggled.text, selection: selectedRange()))
            return
        }
        super.mouseDown(with: event)
    }

    private func openLinkAtCaret() {
        let caret = selectedRange().location
        let ns = string as NSString
        let line = ns.lineRange(for: NSRange(location: caret, length: 0))
        let matches = MarkdownStyler.linkDetector.matches(in: string, range: line)
        if let url = matches.first(where: { NSLocationInRange(caret, $0.range) || caret == NSMaxRange($0.range) })?.url {
            NSWorkspace.shared.open(url)
        }
    }
}
