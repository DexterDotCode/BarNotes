import Foundation
@testable import BarNotesCore

/// Test notation: `«abc»` marks a selection, `|` marks a caret. Square brackets
/// are left alone so Markdown task markers like `- [ ]` can appear in tests.
/// Example: `"**«bold»** text"`.
enum EditMarkup {
    static func parse(_ markup: String) -> TextEdit {
        var text = ""
        var start: Int?
        var end: Int?
        for ch in markup {
            switch ch {
            case "«": start = text.utf16.count
            case "»": end = text.utf16.count
            case "|": start = text.utf16.count; end = start
            default: text.append(ch)
            }
        }
        let s = start ?? text.utf16.count
        return TextEdit(text: text, selection: NSRange(location: s, length: (end ?? s) - s))
    }

    static func render(_ edit: TextEdit) -> String {
        let u = Array(edit.text.utf16)
        let s = edit.selection.location
        let e = edit.selection.location + edit.selection.length
        func str(_ r: Range<Int>) -> String { String(utf16CodeUnits: Array(u[r]), count: r.count) }
        if edit.selection.length == 0 { return str(0..<s) + "|" + str(s..<u.count) }
        return str(0..<s) + "«" + str(s..<e) + "»" + str(e..<u.count)
    }
}
