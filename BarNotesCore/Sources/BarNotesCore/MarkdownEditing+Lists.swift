import Foundation

/// A text split into lines at `\n`, with conversion between UTF-16 offsets and
/// (line, column) points.
private struct LineDoc {
    struct Point { var line: Int; var column: Int }

    var lines: [String]

    init(_ text: String) {
        lines = text.components(separatedBy: "\n")
    }

    var text: String { lines.joined(separator: "\n") }

    func point(at offset: Int) -> Point {
        var remaining = offset
        for (index, line) in lines.enumerated() {
            let length = line.utf16.count
            if remaining <= length { return Point(line: index, column: remaining) }
            remaining -= length + 1
        }
        return Point(line: lines.count - 1, column: lines[lines.count - 1].utf16.count)
    }

    func offset(of point: Point) -> Int {
        var offset = 0
        for index in 0..<point.line { offset += lines[index].utf16.count + 1 }
        return offset + point.column
    }

    /// The lines a selection touches. A selection that ends at the very start of a
    /// line does not touch that line.
    func touchedLines(_ selection: NSRange) -> ClosedRange<Int> {
        let start = point(at: selection.location)
        let end = point(at: NSMaxRange(selection))
        let last = selection.length > 0 && end.column == 0 && end.line > start.line ? end.line - 1 : end.line
        return start.line...last
    }
}

extension MarkdownEditing {
    // MARK: Return

    /// Return on a list line: continue the list, or leave it when the item is empty.
    /// `nil` means "not a list context, let the text view handle the key".
    public static func returnKey(_ edit: TextEdit) -> TextEdit? {
        guard edit.selection.length == 0 else { return nil }
        var doc = LineDoc(edit.text)
        let caret = doc.point(at: edit.selection.location)
        let line = MarkdownLine(doc.lines[caret.line])
        guard let kind = line.block.listKind else { return nil }

        if line.content.isEmpty {
            doc.lines[caret.line] = ""
            return renumbered(TextEdit(text: doc.text, selection: NSRange(location: doc.offset(of: .init(line: caret.line, column: 0)), length: 0)))
        }

        let markerEnd = line.indent + line.marker.count
        let split = String.Index(utf16Offset: max(caret.column, markerEnd), in: doc.lines[caret.line])
        let head = String(doc.lines[caret.line][..<split])
        let tail = String(doc.lines[caret.line][split...])
        let nextMarker: String
        switch (kind, line.block) {
        case (.bullet, _): nextMarker = line.marker
        case (.task, _): nextMarker = "- [ ] "
        case (.numbered, .numbered(let n)): nextMarker = "\(n + 1). "
        case (.numbered, _): nextMarker = "1. "
        }
        let newLine = String(repeating: " ", count: line.indent) + nextMarker + tail
        doc.lines.replaceSubrange(caret.line...caret.line, with: [head, newLine])
        let newCaret = LineDoc.Point(line: caret.line + 1, column: line.indent + nextMarker.count)
        return renumbered(TextEdit(text: doc.text, selection: NSRange(location: doc.offset(of: newCaret), length: 0)))
    }

    // MARK: Indent

    /// Indent selected list lines by two spaces. `nil` when no selected line is a list item.
    public static func indent(_ edit: TextEdit) -> TextEdit? { shiftIndent(edit, by: 2) }

    /// Outdent selected list lines by up to two spaces.
    public static func outdent(_ edit: TextEdit) -> TextEdit? { shiftIndent(edit, by: -2) }

    private static func shiftIndent(_ edit: TextEdit, by amount: Int) -> TextEdit? {
        var doc = LineDoc(edit.text)
        let touched = doc.touchedLines(edit.selection)
        let listLines = touched.filter { MarkdownLine(doc.lines[$0]).block.listKind != nil }
        guard !listLines.isEmpty else { return nil }

        var change: [Int: Int] = [:]
        for index in listLines {
            let indent = MarkdownLine(doc.lines[index]).indent
            if amount > 0 {
                doc.lines[index] = String(repeating: " ", count: amount) + doc.lines[index]
                change[index] = amount
            } else {
                let removed = min(-amount, indent)
                doc.lines[index].removeFirst(removed)
                change[index] = -removed
            }
        }

        let original = LineDoc(edit.text)
        func shifted(_ offset: Int, isSelectionStart: Bool) -> Int {
            let p = original.point(at: offset)
            let delta = change[p.line] ?? 0
            let keepsStart = isSelectionStart && edit.selection.length > 0 && p.column == 0
            let column = keepsStart ? p.column : max(0, p.column + delta)
            return doc.offset(of: .init(line: p.line, column: column))
        }
        let start = shifted(edit.selection.location, isSelectionStart: true)
        let end = shifted(NSMaxRange(edit.selection), isSelectionStart: false)
        return renumbered(TextEdit(text: doc.text, selection: NSRange(location: start, length: end - start)))
    }

    // MARK: Renumbering

    /// Renumber every numbered list from 1. Each indent level counts separately, and a
    /// blank line or body text ends the list at that level and deeper.
    static func renumbered(_ edit: TextEdit) -> TextEdit {
        let original = LineDoc(edit.text)
        var doc = original
        var counters: [Int: Int] = [:]
        var columnShift: [Int: (from: Int, delta: Int)] = [:]

        for (index, text) in original.lines.enumerated() {
            let line = MarkdownLine(text)
            if text.allSatisfy({ $0 == " " }) {
                counters.removeAll()
                continue
            }
            counters = counters.filter { $0.key <= line.indent }
            guard case .numbered = line.block else {
                counters[line.indent] = nil
                continue
            }
            let number = counters[line.indent] ?? 1
            counters[line.indent] = number + 1
            let marker = "\(number). "
            doc.lines[index] = String(repeating: " ", count: line.indent) + marker + line.content
            columnShift[index] = (line.indent + line.marker.count, marker.count - line.marker.count)
        }

        func mapped(_ offset: Int) -> Int {
            let p = original.point(at: offset)
            guard let shift = columnShift[p.line] else { return doc.offset(of: p) }
            let column = p.column >= shift.from ? p.column + shift.delta : min(p.column, shift.from + shift.delta)
            return doc.offset(of: .init(line: p.line, column: column))
        }
        let start = mapped(edit.selection.location)
        let end = mapped(NSMaxRange(edit.selection))
        return TextEdit(text: doc.text, selection: NSRange(location: start, length: end - start))
    }

    // MARK: Line move

    public static func moveLinesUp(_ edit: TextEdit) -> TextEdit { moveLines(edit, down: false) }
    public static func moveLinesDown(_ edit: TextEdit) -> TextEdit { moveLines(edit, down: true) }

    private static func moveLines(_ edit: TextEdit, down: Bool) -> TextEdit {
        let original = LineDoc(edit.text)
        let block = original.touchedLines(edit.selection)
        guard down ? block.upperBound < original.lines.count - 1 : block.lowerBound > 0 else { return edit }

        var doc = original
        let neighbour = down ? block.upperBound + 1 : block.lowerBound - 1
        let moved = doc.lines.remove(at: neighbour)
        doc.lines.insert(moved, at: down ? block.lowerBound : block.upperBound)

        func newLine(_ line: Int) -> Int {
            if line == neighbour { return down ? block.lowerBound : block.upperBound }
            return block.contains(line) ? line + (down ? 1 : -1) : line
        }
        func mapped(_ offset: Int, selectionEnd: Bool) -> Int {
            let p = original.point(at: offset)
            // An end at the start of the line after the block belongs to the block.
            if selectionEnd, edit.selection.length > 0, p.column == 0, p.line == block.upperBound + 1 {
                let last = LineDoc.Point(line: newLine(block.upperBound), column: doc.lines[newLine(block.upperBound)].utf16.count)
                return min(doc.offset(of: last) + 1, doc.text.utf16.count)
            }
            return doc.offset(of: .init(line: newLine(p.line), column: p.column))
        }
        let start = mapped(edit.selection.location, selectionEnd: false)
        let end = mapped(NSMaxRange(edit.selection), selectionEnd: true)
        return renumbered(TextEdit(text: doc.text, selection: NSRange(location: start, length: end - start)))
    }

    // MARK: Task auto-convert

    /// Run after a space is typed: `[] ` at the start of a line, after any indent,
    /// becomes a task item. `nil` when the line before the caret is anything else.
    public static func autoConvertTask(_ edit: TextEdit) -> TextEdit? {
        guard edit.selection.length == 0 else { return nil }
        var doc = LineDoc(edit.text)
        let caret = doc.point(at: edit.selection.location)
        let line = doc.lines[caret.line]
        let typed = String(line.utf16.prefix(caret.column))!
        let indent = typed.prefix(while: { $0 == " " }).count
        guard typed.dropFirst(indent) == "[] " else { return nil }

        let marker = "- [ ] "
        let start = String.Index(utf16Offset: indent, in: line)
        let end = String.Index(utf16Offset: caret.column, in: line)
        doc.lines[caret.line].replaceSubrange(start..<end, with: marker)
        let newCaret = LineDoc.Point(line: caret.line, column: indent + marker.utf16.count)
        return TextEdit(text: doc.text, selection: NSRange(location: doc.offset(of: newCaret), length: 0))
    }

    // MARK: Task toggle

    /// The `[ ]` or `[x]` of the task on the line holding the selection start, as a
    /// range in the whole text; `nil` if the line is not a task.
    public static func checkboxRange(_ edit: TextEdit) -> NSRange? {
        let doc = LineDoc(edit.text)
        let p = doc.point(at: edit.selection.location)
        guard let columns = MarkdownLine(doc.lines[p.line]).checkboxColumns else { return nil }
        return NSRange(location: doc.offset(of: .init(line: p.line, column: columns.location)), length: columns.length)
    }

    /// Check or uncheck the task on the line holding the selection start; `nil` if the
    /// line is not a task.
    public static func toggleTask(_ edit: TextEdit) -> TextEdit? {
        var doc = LineDoc(edit.text)
        let p = doc.point(at: edit.selection.location)
        let line = MarkdownLine(doc.lines[p.line])
        guard case .task(let checked) = line.block, let columns = line.checkboxColumns else { return nil }
        let mark = String.Index(utf16Offset: columns.location + 1, in: doc.lines[p.line])
        doc.lines[p.line].replaceSubrange(mark...mark, with: checked ? " " : "x")
        return TextEdit(text: doc.text, selection: edit.selection)
    }
}

extension MarkdownLine {
    /// The UTF-16 columns of the `[ ]` or `[x]` in a task line's `- [ ] ` marker; `nil`
    /// for any other line. The only place that knows where a task's checkbox sits.
    var checkboxColumns: NSRange? {
        guard case .task = block else { return nil }
        return NSRange(location: indent + 2, length: 3)
    }
}
