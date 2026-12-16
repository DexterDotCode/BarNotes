import Foundation

/// A text buffer and its selection. `selection` is in UTF-16 units, the
/// coordinates `NSTextView` uses; a zero length means a caret.
public struct TextEdit: Equatable, Sendable {
    public var text: String
    public var selection: NSRange

    public init(text: String, selection: NSRange) {
        self.text = text
        self.selection = selection
    }
}

/// Replace `range` of a text (UTF-16 units) with `text`.
public struct TextReplacement: Equatable, Sendable {
    public var range: NSRange
    public var text: String
}

/// Pure Markdown editing operations: `(text, selection) -> (text, selection)`.
public enum MarkdownEditing {
    public static func toggleBold(_ edit: TextEdit) -> TextEdit { toggleEmphasis(edit, markers: 2) }
    public static func toggleItalic(_ edit: TextEdit) -> TextEdit { toggleEmphasis(edit, markers: 1) }

    // MARK: Minimal replacement

    /// The smallest single replacement that turns `old` into `new`, so undo steps stay
    /// small and the scroll position holds; `nil` when the texts are equal. It never
    /// splits a surrogate pair.
    public static func minimalReplacement(from old: String, to new: String) -> TextReplacement? {
        let a = Array(old.utf16), b = Array(new.utf16)
        let limit = min(a.count, b.count)
        var prefix = 0
        while prefix < limit, a[prefix] == b[prefix] { prefix += 1 }
        if prefix > 0, UTF16.isLeadSurrogate(a[prefix - 1]) { prefix -= 1 }
        var suffix = 0
        while suffix < limit - prefix, a[a.count - 1 - suffix] == b[b.count - 1 - suffix] { suffix += 1 }
        if suffix > 0, UTF16.isTrailSurrogate(a[a.count - suffix]) { suffix -= 1 }

        let range = NSRange(location: prefix, length: a.count - prefix - suffix)
        let text = String(decoding: b[prefix..<(b.count - suffix)], as: UTF16.self)
        if range.length == 0 && text.isEmpty { return nil }
        return TextReplacement(range: range, text: text)
    }

    // MARK: Links

    /// The link under the caret, or ending right before it, on the caret's line.
    public static func link(at edit: TextEdit) -> URL? {
        let ns = edit.text as NSString
        let caret = edit.selection.location
        let line = ns.lineRange(for: NSRange(location: caret, length: 0))
        return MarkdownPattern.link.matches(in: edit.text, range: line)
            .first { NSLocationInRange(caret, $0.range) || caret == NSMaxRange($0.range) }?.url
    }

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
