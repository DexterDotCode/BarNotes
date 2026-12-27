import AppKit
import BarNotesCore

/// The editing surface: an `NSTextView` that routes Markdown keys to `MarkdownEditing`.
/// Everything with logic lives in `MarkdownEditing`; this class only translates events
/// and applies the resulting edits.
final class MarkdownTextView: NSTextView {
    /// Called with +1 or -1 for ⌘+ and ⌘-.
    var onFontSizeStep: ((Int) -> Void)?

    private var currentEdit: TextEdit { TextEdit(text: string, selection: selectedRange()) }

    /// The block style of the selected lines, or `nil` when they are mixed.
    var blockStyle: MarkdownEditing.BlockStyle? { MarkdownEditing.blockStyle(of: currentEdit) }

    // MARK: Checkboxes

    /// Draws a checkbox over each task's clear `[ ]`. This needs the TextKit 1 layout
    /// manager, which `MarkdownEditor` asks for.
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard let storage = textStorage, let layout = layoutManager, let container = textContainer else { return }
        let origin = textContainerOrigin
        let glyphs = layout.glyphRange(forBoundingRect: dirtyRect.offsetBy(dx: -origin.x, dy: -origin.y), in: container)
        let characters = layout.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)
        storage.enumerateAttribute(.taskCheckbox, in: characters) { value, range, _ in
            guard let checked = value as? Bool,
                  let font = storage.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont else { return }
            let glyph = layout.glyphIndexForCharacter(at: range.location)
            let line = layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil)
            let position = layout.location(forGlyphAt: glyph)
            let side = (font.pointSize * 16 / 15).rounded()
            let middle = origin.y + line.minY + position.y - font.capHeight / 2
            Self.drawCheckbox(checked, in: NSRect(x: origin.x + line.minX + position.x, y: (middle - side / 2).rounded(),
                                                  width: side, height: side))
        }
    }

    private static func drawCheckbox(_ checked: Bool, in rect: NSRect) {
        let radius = rect.width * 0.28
        if checked {
            NSColor.controlAccentColor.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            // The view is flipped, so y grows downwards.
            let tick = NSBezierPath()
            tick.move(to: NSPoint(x: rect.minX + rect.width * 0.30, y: rect.minY + rect.height * 0.53))
            tick.line(to: NSPoint(x: rect.minX + rect.width * 0.44, y: rect.minY + rect.height * 0.67))
            tick.line(to: NSPoint(x: rect.minX + rect.width * 0.70, y: rect.minY + rect.height * 0.33))
            tick.lineWidth = rect.width * 0.11
            tick.lineCapStyle = .round
            tick.lineJoinStyle = .round
            NSColor.white.setStroke()
            tick.stroke()
        } else {
            let isDark = NSAppearance.currentDrawing().bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let path = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: radius, yRadius: radius)
            NSColor.white.withAlphaComponent(isDark ? 0.12 : 0.55).setFill()
            path.fill()
            NSColor.labelColor.withAlphaComponent(isDark ? 0.4 : 0.3).setStroke()
            path.stroke()
        }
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
