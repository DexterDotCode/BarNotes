import Foundation
import Testing
@testable import BarNotesCore

@Suite struct NoteContentTests {
    private func note(_ body: String) -> NoteContent {
        NoteContent(id: UUID(), body: body, createdAt: .now, editedAt: .now, deletedAt: nil)
    }

    @Test(arguments: [
        ("", "New Note"),
        (" \n\t\n", "New Note"),
        ("Hello", "Hello"),
        ("Hello\nworld", "Hello"),
        ("\n\n  Hello  \nworld", "Hello"),
        ("# Shopping\n- milk", "Shopping"),
        ("### Deep", "Deep"),
        ("- [ ] Buy milk\nlater", "Buy milk"),
        ("- [x] Done", "Done"),
        ("  - nested", "nested"),
        ("12. Twelfth", "Twelfth"),
        ("#### Not a heading", "#### Not a heading"),
        ("#", "#"),
        ("- ", "-"),
        ("🎉 Party", "🎉 Party"),
    ])
    func title(body: String, expected: String) {
        #expect(note(body).title == expected)
    }

    @Test(arguments: [
        ("", ""),
        ("Hello", ""),
        ("Hello\nworld", "world"),
        ("Hello\nbig\nworld", "big world"),
        ("a\n\n  b  \n\n\nc", "b c"),
        ("# Shopping\n- milk\n- eggs", "- milk - eggs"),
        ("- [ ] a\n- [x] b", "- [x] b"),
        ("Title\r\nnext", "next"),
    ])
    func snippet(body: String, expected: String) {
        #expect(note(body).snippet == expected)
    }

    @Test(arguments: [
        ("", 0),
        ("   \n\n", 0),
        ("word", 1),
        ("one two\n\nthree", 3),
        ("Hello, world!", 2),
        ("**bold** and *italic*", 3),
        ("# Title", 1),
        ("### Three hashes", 2),
        ("#### Four", 2),
        ("- milk\n* eggs", 2),
        ("1. first\n10. tenth", 2),
        ("- [ ] buy milk\n- [x] done", 3),
        ("  - nested item", 2),
        ("- ", 0),
        ("🎉 party", 2),
    ])
    func wordCountIgnoresBlockMarkers(body: String, expected: Int) {
        #expect(note(body).wordCount == expected)
    }
}
