import Foundation
import Testing
@testable import BarNotesCore

@Suite struct MarkdownLineTests {
    /// A line and the parts `MarkdownLine` should split it into.
    struct Row: Sendable, CustomTestStringConvertible {
        let line: String
        let indent: Int
        let marker: String
        let block: MarkdownBlock
        let content: String

        init(_ line: String, indent: Int, marker: String, block: MarkdownBlock, content: String) {
            self.line = line
            self.indent = indent
            self.marker = marker
            self.block = block
            self.content = content
        }

        var testDescription: String { line.debugDescription }
    }

    /// Every line shape the parser knows, with the indent, marker, block and
    /// content it should split into.
    static let rows: [Row] = [
        // Every block kind
        Row("hello", indent: 0, marker: "", block: .body, content: "hello"),
        Row("# Title", indent: 0, marker: "# ", block: .heading(1), content: "Title"),
        Row("## Title", indent: 0, marker: "## ", block: .heading(2), content: "Title"),
        Row("### Title", indent: 0, marker: "### ", block: .heading(3), content: "Title"),
        Row("- item", indent: 0, marker: "- ", block: .bullet, content: "item"),
        Row("* item", indent: 0, marker: "* ", block: .bullet, content: "item"),
        Row("1. item", indent: 0, marker: "1. ", block: .numbered(1), content: "item"),
        Row("42. item", indent: 0, marker: "42. ", block: .numbered(42), content: "item"),
        Row("0. item", indent: 0, marker: "0. ", block: .numbered(0), content: "item"),
        Row("123456789. item", indent: 0, marker: "123456789. ", block: .numbered(123_456_789), content: "item"),
        Row("- [ ] todo", indent: 0, marker: "- [ ] ", block: .task(checked: false), content: "todo"),
        Row("- [x] done", indent: 0, marker: "- [x] ", block: .task(checked: true), content: "done"),
        Row("- [X] done", indent: 0, marker: "- [X] ", block: .task(checked: true), content: "done"),

        // Headings that fall back to body text
        Row("#Title", indent: 0, marker: "", block: .body, content: "#Title"),
        Row("#### Title", indent: 0, marker: "", block: .body, content: "#### Title"),
        Row("#", indent: 0, marker: "", block: .body, content: "#"),
        Row("# ", indent: 0, marker: "# ", block: .heading(1), content: ""),
        Row("  # Title", indent: 2, marker: "# ", block: .heading(1), content: "Title"),

        // Indented items of every list kind
        Row("  - item", indent: 2, marker: "- ", block: .bullet, content: "item"),
        Row("    * item", indent: 4, marker: "* ", block: .bullet, content: "item"),
        Row("   3. item", indent: 3, marker: "3. ", block: .numbered(3), content: "item"),
        Row("  - [ ] todo", indent: 2, marker: "- [ ] ", block: .task(checked: false), content: "todo"),
        Row("      - [x] done", indent: 6, marker: "- [x] ", block: .task(checked: true), content: "done"),
        Row("  plain", indent: 2, marker: "", block: .body, content: "plain"),

        // Near-miss markers
        Row("-item", indent: 0, marker: "", block: .body, content: "-item"),
        Row("*item", indent: 0, marker: "", block: .body, content: "*item"),
        Row("1.item", indent: 0, marker: "", block: .body, content: "1.item"),
        Row("1)", indent: 0, marker: "", block: .body, content: "1)"),
        Row("-", indent: 0, marker: "", block: .body, content: "-"),
        Row("- ", indent: 0, marker: "- ", block: .bullet, content: ""),
        Row("1.", indent: 0, marker: "", block: .body, content: "1."),
        Row("1. ", indent: 0, marker: "1. ", block: .numbered(1), content: ""),
        Row("[] todo", indent: 0, marker: "", block: .body, content: "[] todo"),
        Row("[ ] todo", indent: 0, marker: "", block: .body, content: "[ ] todo"),
        Row("- [] todo", indent: 0, marker: "- ", block: .bullet, content: "[] todo"),
        Row("-[ ] todo", indent: 0, marker: "", block: .body, content: "-[ ] todo"),
        Row("- [ ]", indent: 0, marker: "- ", block: .bullet, content: "[ ]"),
        Row("- [ ] ", indent: 0, marker: "- [ ] ", block: .task(checked: false), content: ""),
        Row("- [y] todo", indent: 0, marker: "- ", block: .bullet, content: "[y] todo"),
        Row("+ item", indent: 0, marker: "", block: .body, content: "+ item"),
        Row("1234567890. item", indent: 0, marker: "", block: .body, content: "1234567890. item"),
        Row("１. item", indent: 0, marker: "", block: .body, content: "１. item"),
        Row("\t- item", indent: 0, marker: "", block: .body, content: "\t- item"),

        // Empty, whitespace-only and multi-byte lines
        Row("", indent: 0, marker: "", block: .body, content: ""),
        Row("   ", indent: 3, marker: "", block: .body, content: ""),
        Row("🎉", indent: 0, marker: "", block: .body, content: "🎉"),
        Row("# 日本語", indent: 0, marker: "# ", block: .heading(1), content: "日本語"),
        Row("  - 👍🏽 ok", indent: 2, marker: "- ", block: .bullet, content: "👍🏽 ok"),
        Row("7. 👨‍👩‍👧 family", indent: 0, marker: "7. ", block: .numbered(7), content: "👨‍👩‍👧 family"),
        Row("  - [x] 🎉 party", indent: 2, marker: "- [x] ", block: .task(checked: true), content: "🎉 party"),
    ]

    @Test(arguments: rows)
    func parse(row: Row) {
        let parsed = MarkdownLine(row.line)
        #expect(parsed.indent == row.indent)
        #expect(parsed.marker == row.marker)
        #expect(parsed.block == row.block)
        #expect(parsed.content == row.content)
    }

    @Test(arguments: rows.map(\.line))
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
