import AppKit
import BarNotesCore

/// The editing surface: an `NSTextView` that routes Markdown keys to `MarkdownEditing`.
/// Everything with logic lives in `MarkdownEditing`; this class only translates events
/// and applies the resulting edits.
final class MarkdownTextView: NSTextView {
    /// Called with +1 or -1 for ⌘+ and ⌘-.
    var onFontSizeStep: ((Int) -> Void)?
    /// Opens the link at the caret for ⌘↩. Tests replace it.
    var openURL: (URL) -> Void = { NSWorkspace.shared.open($0) }

    private var currentEdit: TextEdit { TextEdit(text: string, selection: selectedRange()) }

    /// The block style of the selected lines, or `nil` when they are mixed.
    var blockStyle: MarkdownEditing.BlockStyle? { MarkdownEditing.blockStyle(of: currentEdit) }

    // MARK: Checkboxes

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        for checkbox in TaskCheckbox.touching(dirtyRect, in: self) { checkbox.draw() }
    }

    /// Toggles the task whose drawn checkbox holds `point`; `false` if there is none.
    func toggleTask(at point: NSPoint) -> Bool {
        guard let checkbox = TaskCheckbox.at(point, in: self), let toggled = MarkdownEditing.toggleTask(
            TextEdit(text: string, selection: checkbox.range)) else { return false }
        apply(TextEdit(text: toggled.text, selection: selectedRange()))
        return true
    }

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

    /// Performs an editor command. Shortcuts and the Format bar's buttons both come
    /// here, so an edit is the same however the user triggers it. The text style menu
    /// uses `setBlockStyle` instead. Panel commands are ignored.
    func perform(_ command: Command) {
        switch command {
        case .bold: apply(MarkdownEditing.toggleBold(currentEdit))
        case .italic: apply(MarkdownEditing.toggleItalic(currentEdit))
        case .heading1: apply(MarkdownEditing.toggleBlockStyle(.heading(1), currentEdit))
        case .heading2: apply(MarkdownEditing.toggleBlockStyle(.heading(2), currentEdit))
        case .heading3: apply(MarkdownEditing.toggleBlockStyle(.heading(3), currentEdit))
        case .body: apply(MarkdownEditing.setBlockStyle(.body, currentEdit))
        case .bulletedList: apply(MarkdownEditing.toggleBlockStyle(.list(.bullet), currentEdit))
        case .numberedList: apply(MarkdownEditing.toggleBlockStyle(.list(.numbered), currentEdit))
        case .taskList: apply(MarkdownEditing.toggleBlockStyle(.list(.task), currentEdit))
        case .textSizeUp: onFontSizeStep?(1)
        case .textSizeDown: onFontSizeStep?(-1)
        case .openLink: openLinkAtCaret()
        case .moveLineUp: apply(MarkdownEditing.moveLinesUp(currentEdit))
        case .moveLineDown: apply(MarkdownEditing.moveLinesDown(currentEdit))
        case .newNote, .previousNote, .nextNote, .search, .delete, .pin, .close: break
        }
    }

    /// Gives every selected line a block style, where a shortcut would toggle it.
    func setBlockStyle(_ style: MarkdownEditing.BlockStyle) {
        apply(MarkdownEditing.setBlockStyle(style, currentEdit))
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
        if (string as? String) == " ", let edit = MarkdownEditing.autoConvertTask(currentEdit) { apply(edit) }
    }

    override func paste(_ sender: Any?) {
        pasteAsPlainText(sender)
    }

    // MARK: Mouse and links

    /// A click on a task's checkbox toggles it instead of placing the caret.
    override func mouseDown(with event: NSEvent) {
        if toggleTask(at: convert(event.locationInWindow, from: nil)) { return }
        super.mouseDown(with: event)
    }

    private func openLinkAtCaret() {
        if let url = MarkdownEditing.link(at: currentEdit) { openURL(url) }
    }
}
