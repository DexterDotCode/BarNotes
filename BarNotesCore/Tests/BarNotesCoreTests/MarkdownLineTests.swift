import Foundation
import Testing
@testable import BarNotesCore

@Suite struct MarkdownLineTests {
    /// Every line shape the parser knows, with the indent, marker, block and
    /// content it should split into.
    static let lines: [(String, Int, String, MarkdownBlock, String)] = [
        // Every block kind
        ("hello", 0, "", .body, "hello"),
        ("# Title", 0, "# ", .heading(1), "Title"),
        ("## Title", 0, "## ", .heading(2), "Title"),
        ("### Title", 0, "### ", .heading(3), "Title"),
        ("- item", 0, "- ", .bullet, "item"),
        ("* item", 0, "* ", .bullet, "item"),
        ("1. item", 0, "1. ", .numbered(1), "item"),
        ("42. item", 0, "42. ", .numbered(42), "item"),
        ("0. item", 0, "0. ", .numbered(0), "item"),
        ("123456789. item", 0, "123456789. ", .numbered(123_456_789), "item"),
        ("- [ ] todo", 0, "- [ ] ", .task(checked: false), "todo"),
        ("- [x] done", 0, "- [x] ", .task(checked: true), "done"),
        ("- [X] done", 0, "- [X] ", .task(checked: true), "done"),

        // Headings that fall back to body text
        ("#Title", 0, "", .body, "#Title"),
        ("#### Title", 0, "", .body, "#### Title"),
        ("#", 0, "", .body, "#"),
        ("# ", 0, "# ", .heading(1), ""),
        ("  # Title", 2, "# ", .heading(1), "Title"),

        // Indented items of every list kind
        ("  - item", 2, "- ", .bullet, "item"),
        ("    * item", 4, "* ", .bullet, "item"),
        ("   3. item", 3, "3. ", .numbered(3), "item"),
        ("  - [ ] todo", 2, "- [ ] ", .task(checked: false), "todo"),
        ("      - [x] done", 6, "- [x] ", .task(checked: true), "done"),
        ("  plain", 2, "", .body, "plain"),

        // Near-miss markers
        ("-item", 0, "", .body, "-item"),
        ("*item", 0, "", .body, "*item"),
        ("1.item", 0, "", .body, "1.item"),
        ("1)", 0, "", .body, "1)"),
        ("-", 0, "", .body, "-"),
        ("- ", 0, "- ", .bullet, ""),
        ("1.", 0, "", .body, "1."),
        ("1. ", 0, "1. ", .numbered(1), ""),
        ("[] todo", 0, "", .body, "[] todo"),
        ("[ ] todo", 0, "", .body, "[ ] todo"),
        ("- [] todo", 0, "- ", .bullet, "[] todo"),
        ("-[ ] todo", 0, "", .body, "-[ ] todo"),
        ("- [ ]", 0, "- ", .bullet, "[ ]"),
        ("- [ ] ", 0, "- [ ] ", .task(checked: false), ""),
        ("- [y] todo", 0, "- ", .bullet, "[y] todo"),
        ("+ item", 0, "", .body, "+ item"),
        ("1234567890. item", 0, "", .body, "1234567890. item"),
        ("１. item", 0, "", .body, "１. item"),
        ("\t- item", 0, "", .body, "\t- item"),

        // Empty, whitespace-only and multi-byte lines
        ("", 0, "", .body, ""),
        ("   ", 3, "", .body, ""),
        ("🎉", 0, "", .body, "🎉"),
        ("# 日本語", 0, "# ", .heading(1), "日本語"),
        ("  - 👍🏽 ok", 2, "- ", .bullet, "👍🏽 ok"),
        ("7. 👨‍👩‍👧 family", 0, "7. ", .numbered(7), "👨‍👩‍👧 family"),
        ("  - [x] 🎉 party", 2, "- [x] ", .task(checked: true), "🎉 party"),
    ]

    @Test(arguments: lines)
    func parse(line: String, indent: Int, marker: String, block: MarkdownBlock, content: String) {
        let parsed = MarkdownLine(line)
        #expect(parsed.indent == indent)
        #expect(parsed.marker == marker)
        #expect(parsed.block == block)
        #expect(parsed.content == content)
    }

    @Test(arguments: lines.map(\.0))
    func indentMarkerAndContentRebuildTheLine(line: String) {
        let parsed = MarkdownLine(line)
        #expect(String(repeating: " ", count: parsed.indent) + parsed.marker + parsed.content == line)
    }

    @Test(arguments: [
        ("- [ ] a", "[ ]"),
        ("- [x] a", "[x]"),
        ("  - [X] 🎉", "[X]"),
        ("    - [ ] 👨‍👩‍👧", "[ ]"),
    ])
    func checkboxColumnsCoverTheBrackets(line: String, checkbox: String) throws {
        let columns = try #require(MarkdownLine(line).checkboxColumns)
        #expect((line as NSString).substring(with: columns) == checkbox)
    }

    @Test(arguments: ["a", "- a", "1. a", "# a", "- [] a", ""])
    func onlyTasksHaveCheckboxColumns(line: String) {
        #expect(MarkdownLine(line).checkboxColumns == nil)
    }
}
