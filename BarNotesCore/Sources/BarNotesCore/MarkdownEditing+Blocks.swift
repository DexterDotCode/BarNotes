import Foundation

/// The block-level role of a line, decided by its marker.
public enum MarkdownBlock: Equatable, Sendable {
    case body
    case heading(Int)
    case bullet
    case numbered(Int)
    case task(checked: Bool)
}

/// One line split into leading indent, block marker and content. Markers are ASCII,
/// so their lengths are the same in characters and UTF-16 units.
public struct MarkdownLine: Equatable, Sendable {
    public var indent: Int
    public var marker: String
    public var block: MarkdownBlock
    public var content: String

    public init(_ line: String) {
        let spaces = line.prefix(while: { $0 == " " })
        indent = spaces.count
        let rest = line.dropFirst(indent)

        func take(_ marker: String, _ block: MarkdownBlock) -> Bool {
            guard rest.hasPrefix(marker) else { return false }
            self.marker = marker
            self.block = block
            content = String(rest.dropFirst(marker.count))
            return true
        }
        marker = ""
        block = .body
        content = String(rest)

        if take("- [ ] ", .task(checked: false)) || take("- [x] ", .task(checked: true))
            || take("- [X] ", .task(checked: true)) || take("- ", .bullet) || take("* ", .bullet) {
            return
        }
        let hashes = rest.prefix(while: { $0 == "#" }).count
        if (1...3).contains(hashes), rest.dropFirst(hashes).hasPrefix(" ") {
            _ = take(String(repeating: "#", count: hashes) + " ", .heading(hashes))
            return
        }
        let digits = rest.prefix(while: { $0.isASCII && $0.isNumber })
        if !digits.isEmpty, digits.count <= 9, rest.dropFirst(digits.count).hasPrefix(". "),
           let number = Int(digits) {
            _ = take("\(digits). ", .numbered(number))
        }
    }
}

extension MarkdownEditing {
    public enum ListKind: Equatable, Sendable {
        case bullet, numbered, task
    }

    /// What a line is, without its number or checked state. A list is one style
    /// whatever its numbers are and whichever of its tasks are checked.
    public enum BlockStyle: Equatable, Sendable {
        case body
        /// A heading level, 1...3.
        case heading(Int)
        case list(ListKind)
    }

    /// The block style that every selected line has, or `nil` when they are mixed.
    /// A blank line is body text. A selection that ends at the very start of a line
    /// does not include that line.
    public static func blockStyle(of edit: TextEdit) -> BlockStyle? {
        let styles = selectedLines(edit).map(\.line.block.style)
        return styles.allSatisfy { $0 == styles[0] } ? styles[0] : nil
    }

    /// Give every selected line a block style. Nothing changes if they all have it.
    /// Body text removes heading and list markers.
    public static func setBlockStyle(_ style: BlockStyle, _ edit: TextEdit) -> TextEdit {
        if blockStyle(of: edit) == style { return edit }
        return rewriteMarkers(edit) { lines in
            lines.enumerated().map { index, line in
                switch style {
                case .body: ""
                case .heading(let level): String(repeating: "#", count: level) + " "
                case .list(.bullet): line.block == .bullet ? line.marker : "- "
                case .list(.numbered): "\(index + 1). "
                case .list(.task):
                    if case .task = line.block { line.marker } else { "- [ ] " }
                }
            }
        }
    }

    /// Toggle a block style on the selected lines. If every line already has it, they
    /// return to body text; otherwise every line gets it.
    public static func toggleBlockStyle(_ style: BlockStyle, _ edit: TextEdit) -> TextEdit {
        setBlockStyle(blockStyle(of: edit) == style ? .body : style, edit)
    }

    // MARK: Line rewriting

    /// The lines the selection touches, never empty, each with its range in the text
    /// (terminator included).
    private static func selectedLines(_ edit: TextEdit) -> [(range: NSRange, line: MarkdownLine)] {
        let ns = edit.text as NSString
        let range = ns.lineRange(for: edit.selection)

        var lineRanges: [NSRange] = []
        var position = range.location
        repeat {
            var start = 0, end = 0, contentsEnd = 0
            ns.getLineStart(&start, end: &end, contentsEnd: &contentsEnd, for: NSRange(location: position, length: 0))
            lineRanges.append(NSRange(location: start, length: end - start))
            position = end
        } while position < NSMaxRange(range)

        return lineRanges.map { ($0, MarkdownLine(ns.substring(with: $0).trimmingTrailingNewline())) }
    }

    /// Replaces the marker of each line touched by the selection and carries the
    /// selection through the change. A position inside a marker lands after the
    /// new marker, and so does one at the start of a line with no marker, so a
    /// caret on a blank line ends up after `- `.
    static func rewriteMarkers(_ edit: TextEdit, _ newMarkers: ([MarkdownLine]) -> [String]) -> TextEdit {
        let ns = edit.text as NSString
        let range = ns.lineRange(for: edit.selection)
        let selected = selectedLines(edit)
        let lineRanges = selected.map(\.range)
        let lines = selected.map(\.line)
        let markers = newMarkers(lines)

        var rebuilt = ""
        var shifts: [Int] = []
        var total = 0
        for (index, line) in lines.enumerated() {
            shifts.append(total)
            total += markers[index].utf16.count - line.marker.utf16.count
            let terminator = String(ns.substring(with: lineRanges[index]).dropFirst(
                line.indent + line.marker.count + line.content.count))
            rebuilt += String(repeating: " ", count: line.indent) + markers[index] + line.content + terminator
        }

        func map(_ p: Int) -> Int {
            if p < range.location { return p }
            if p >= NSMaxRange(range) { return p + total }
            let index = lineRanges.lastIndex { $0.location <= p } ?? 0
            let line = lines[index]
            let markerStart = lineRanges[index].location + line.indent
            let markerEnd = markerStart + line.marker.utf16.count
            if p < markerStart || (p == markerStart && !line.marker.isEmpty) { return p + shifts[index] }
            if p <= markerEnd { return markerStart + markers[index].utf16.count + shifts[index] }
            return p + shifts[index] + markers[index].utf16.count - line.marker.utf16.count
        }

        let text = ns.replacingCharacters(in: range, with: rebuilt)
        let start = map(edit.selection.location)
        let end = map(NSMaxRange(edit.selection))
        return TextEdit(text: text, selection: NSRange(location: start, length: end - start))
    }
}

/// Inline emphasis patterns. They require non-space content next to the markers, so
/// `* item` stays a bullet and `2 * 3 * 4` stays arithmetic.
public enum MarkdownPattern {
    public static let boldItalic = try! NSRegularExpression(pattern: #"\*\*\*(?=\S)(.+?)(?<=\S)\*\*\*"#)
    public static let bold = try! NSRegularExpression(pattern: #"\*\*(?=\S)(.+?)(?<=\S)\*\*"#)
    public static let italic = try! NSRegularExpression(pattern: #"(?<!\*)\*(?=[^\s*])(.+?)(?<=[^\s*])\*(?!\*)"#)
    public static let link = try! NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
}

extension MarkdownEditing {
    /// The note without Markdown markers: headings and emphasis lose their markers,
    /// bullets become `•` and tasks become `☐` or `☑`. Numbers are kept.
    public static func plainText(_ markdown: String) -> String {
        markdown.components(separatedBy: "\n").map { raw in
            let line = MarkdownLine(raw)
            let marker: String
            switch line.block {
            case .body, .heading: marker = ""
            case .bullet: marker = "• "
            case .numbered: marker = line.marker
            case .task(let checked): marker = checked ? "☑ " : "☐ "
            }
            var content = line.content
            for pattern in [MarkdownPattern.boldItalic, MarkdownPattern.bold, MarkdownPattern.italic] {
                content = pattern.stringByReplacingMatches(in: content, range: NSRange(content.startIndex..., in: content), withTemplate: "$1")
            }
            return String(repeating: " ", count: line.indent) + marker + content
        }.joined(separator: "\n")
    }
}

extension MarkdownBlock {
    var style: MarkdownEditing.BlockStyle {
        switch self {
        case .body: .body
        case .heading(let level): .heading(level)
        case .bullet: .list(.bullet)
        case .numbered: .list(.numbered)
        case .task: .list(.task)
        }
    }

    var listKind: MarkdownEditing.ListKind? {
        if case .list(let kind) = style { kind } else { nil }
    }
}

private extension String {
    func trimmingTrailingNewline() -> String {
        var s = self
        while s.last?.isNewline == true { s.removeLast() }
        return s
    }
}
