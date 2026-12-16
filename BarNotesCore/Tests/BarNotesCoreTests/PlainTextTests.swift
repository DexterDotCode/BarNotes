import Testing
@testable import BarNotesCore

@Suite struct PlainTextTests {
    @Test(arguments: [
        ("# Title\nbody", "Title\nbody"),
        ("**bold** and *italic* and ***both***", "bold and italic and both"),
        ("- one\n* two", "• one\n• two"),
        ("1. a\n2. b", "1. a\n2. b"),
        ("- [ ] open\n- [x] done", "☐ open\n☑ done"),
        ("  - nested **x**", "  • nested x"),
        ("2 * 3 * 4", "2 * 3 * 4"),
        ("", ""),
    ])
    func plainText(markdown: String, expected: String) {
        #expect(MarkdownEditing.plainText(markdown) == expected)
    }

    @Test func wordCountSplitsOnWhitespace() {
        let note = NoteContent(id: .init(), body: "one two\n\nthree", createdAt: .now, editedAt: .now, deletedAt: nil)
        #expect(note.wordCount == 3)
    }

    @Test(arguments: [(0, "0 words"), (1, "1 word"), (2, "2 words"), (21, "21 words")])
    func wordCountLabelInflects(count: Int, expected: String) {
        #expect(NoteContent.wordCountLabel(count) == expected)
    }
}
