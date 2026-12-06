import Foundation

/// A text buffer and its selection. `selection` is in UTF-16 units, the
/// coordinates `NSTextView` uses; a zero length means a caret.
struct TextEdit: Equatable {
    var text: String
    var selection: NSRange
}

/// Pure Markdown editing operations: `(text, selection) -> (text, selection)`.
enum MarkdownEditing {
    static func toggleBold(_ edit: TextEdit) -> TextEdit { toggleEmphasis(edit, markers: 2) }
    static func toggleItalic(_ edit: TextEdit) -> TextEdit { toggleEmphasis(edit, markers: 1) }

    // MARK: Emphasis

    /// Bold is `**`, italic is `*`. A run of `*` around the content encodes both:
    /// 1 = italic, 2 = bold, 3 = both. Adding or removing a style changes the run
    /// by its marker count on each side.
    private static func toggleEmphasis(_ edit: TextEdit, markers n: Int) -> TextEdit {
        let ns = edit.text as NSString
        var selection = edit.selection
        var inner = emphasisTarget(in: ns, selection: edit.selection)

        let left = asteriskRun(in: ns, endingAt: inner.location)
        let right = asteriskRun(in: ns, startingAt: NSMaxRange(inner))
        let run = min(left, right)
        let isOn = n == 2 ? run >= 2 : run % 2 == 1

        let markerText = String(repeating: "*", count: n)
        let result = NSMutableString(string: edit.text)
        if isOn {
            result.deleteCharacters(in: NSRange(location: NSMaxRange(inner), length: n))
            result.deleteCharacters(in: NSRange(location: inner.location - n, length: n))
            inner.location -= n
            selection.location -= n
        } else {
            result.insert(markerText, at: NSMaxRange(inner))
            result.insert(markerText, at: inner.location)
            inner.location += n
            selection.location += n
        }
        // A caret stays a caret, even when the styled word was found around it.
        return TextEdit(text: result as String, selection: edit.selection.length == 0 ? selection : inner)
    }

    /// The range to style: the selection (minus markers it already contains), or the
    /// word under the caret, or an empty range at the caret.
    private static func emphasisTarget(in ns: NSString, selection: NSRange) -> NSRange {
        if selection.length > 0 {
            var range = selection
            while range.length >= 2,
                  ns.character(at: range.location) == star,
                  ns.character(at: NSMaxRange(range) - 1) == star {
                range.location += 1
                range.length -= 2
            }
            return range
        }
        var start = selection.location
        var end = selection.location
        while start > 0, isWordUnit(ns.character(at: start - 1)) { start -= 1 }
        while end < ns.length, isWordUnit(ns.character(at: end)) { end += 1 }
        if start == end { return selection }
        return NSRange(location: start, length: end - start)
    }

    private static let star: unichar = 0x2A

    private static func isWordUnit(_ unit: unichar) -> Bool {
        if unit == star { return false }
        guard let scalar = Unicode.Scalar(unit) else { return true }
        return !CharacterSet.whitespacesAndNewlines.contains(scalar)
    }

    private static func asteriskRun(in ns: NSString, endingAt end: Int) -> Int {
        var count = 0
        while end - count > 0, ns.character(at: end - count - 1) == star { count += 1 }
        return count
    }

    private static func asteriskRun(in ns: NSString, startingAt start: Int) -> Int {
        var count = 0
        while start + count < ns.length, ns.character(at: start + count) == star { count += 1 }
        return count
    }
}
