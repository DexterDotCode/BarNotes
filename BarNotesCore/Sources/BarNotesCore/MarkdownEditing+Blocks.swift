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

    /// Toggle a heading level (1...3) on the selected lines; level 0, or the level
    /// the lines already have, returns them to body text.
    public static func setHeading(_ level: Int, _ edit: TextEdit) -> TextEdit {
        rewriteMarkers(edit) { lines in
            let alreadySet = lines.allSatisfy { $0.block == .heading(level) }
            let marker = level > 0 && !alreadySet ? String(repeating: "#", count: level) + " " : ""
            return lines.map { _ in marker }
        }
    }

    /// Toggle a list kind on the selected lines. If every line already has it, the
    /// markers are removed; otherwise every line gets it.
    public static func toggleList(_ kind: ListKind, _ edit: TextEdit) -> TextEdit {
        rewriteMarkers(edit) { lines in
            if lines.allSatisfy({ $0.block.listKind == kind }) { return lines.map { _ in "" } }
            return lines.enumerated().map { index, line in
                switch kind {
                case .bullet: line.block == .bullet ? line.marker : "- "
                case .numbered: "\(index + 1). "
                case .task:
                    if case .task = line.block { line.marker } else { "- [ ] " }
                }
            }
        }
    }

    // MARK: Line rewriting

    /// Replaces the marker of each line touched by the selection and carries the
    /// selection through the change. A position inside a marker lands after the
    /// new marker, and so does one at the start of a line with no marker, so a
    /// caret on a blank line ends up after `- `.
    static func rewriteMarkers(_ edit: TextEdit, _ newMarkers: ([MarkdownLine]) -> [String]) -> TextEdit {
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

        let lines = lineRanges.map { MarkdownLine(ns.substring(with: $0).trimmingTrailingNewline()) }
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
    var listKind: MarkdownEditing.ListKind? {
        switch self {
        case .bullet: .bullet
        case .numbered: .numbered
        case .task: .task
        case .body, .heading: nil
        }
    }
}

private extension String {
    func trimmingTrailingNewline() -> String {
        var s = self
        while s.last?.isNewline == true { s.removeLast() }
        return s
    }
}
