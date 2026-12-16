import Foundation
import Testing
@testable import BarNotesCore

/// The operations the text view runs on clicks, typing and ⌘Return.
@Suite struct EditorOperationsTests {
    private func render(_ edit: TextEdit?) -> String {
        edit.map(EditMarkup.render) ?? "nil"
    }

    /// Input is the text right after the space was typed.
    @Test(arguments: [
        ("[] |", "- [ ] |"),
        ("  [] |", "  - [ ] |"),
        ("[] |rest", "- [ ] |rest"),
        ("a\n[] |\nb", "a\n- [ ] |\nb"),
        ("é\n[] |", "é\n- [ ] |"),
        ("😀\n  [] |", "😀\n  - [ ] |"),
        ("", "nil"),
        ("|", "nil"),
        (" |", "nil"),
        ("[]|", "nil"),
        ("x [] |", "nil"),
        ("[x] |", "nil"),
        ("- [] |", "nil"),
        ("[]  |", "nil"),
        ("«[] »", "nil"),
    ])
    func autoConvertTask(input: String, expected: String) {
        #expect(render(MarkdownEditing.autoConvertTask(EditMarkup.parse(input))) == expected)
    }

    /// Expected marks the checkbox range as a selection.
    @Test(arguments: [
        ("- [ ] a|", "- «[ ]» a"),
        ("|- [x] a", "- «[x]» a"),
        ("  - [X] a|", "  - «[X]» a"),
        ("a\n- [ ] b|", "a\n- «[ ]» b"),
        ("- [ ] a\n|b", "nil"),
        ("😀\n- [ ] é|", "😀\n- «[ ]» é"),
        ("- [ ] |", "- «[ ]» "),
        ("- a|", "nil"),
        ("a|", "nil"),
        ("[ ] a|", "nil"),
        ("", "nil"),
    ])
    func checkboxRange(input: String, expected: String) {
        let edit = EditMarkup.parse(input)
        let range = MarkdownEditing.checkboxRange(edit)
        #expect(render(range.map { TextEdit(text: edit.text, selection: $0) }) == expected)
    }

    @Test(arguments: [
        ("see https://a.com/x| now", "https://a.com/x"),
        ("see |https://a.com/x now", "https://a.com/x"),
        ("see https://a.c|om/x now", "https://a.com/x"),
        ("see https://a.com/x |now", "nil"),
        ("se|e https://a.com/x now", "nil"),
        ("https://a.com\n|b", "nil"),
        ("a|\nhttps://a.com", "nil"),
        ("- [ ] 😀 https://a.com|", "https://a.com"),
        ("https://a.com https://b.com|", "https://b.com"),
        ("no links here|", "nil"),
        ("", "nil"),
        ("|", "nil"),
    ])
    func linkAtCaret(input: String, expected: String) {
        let url = MarkdownEditing.link(at: EditMarkup.parse(input))
        #expect((url?.absoluteString ?? "nil") == expected)
    }

    /// Expected marks the replaced range of the old text, then the replacement.
    @Test(arguments: [
        ("abc", "aXc", "a«b»c", "X"),
        ("abc", "abXc", "ab|c", "X"),
        ("abc", "ac", "a«b»c", ""),
        ("", "abc", "|", "abc"),
        ("abc", "", "«abc»", ""),
        ("abc", "abcd", "abc|", "d"),
        ("abc", "xabc", "|abc", "x"),
        ("aa", "aaa", "aa|", "a"),
        ("a b", "a **b**", "a «b»", "**b**"),
        ("a **b** c", "a b c", "a «**b**» c", "b"),
        ("a😀b", "a😃b", "a«😀»b", "😃"),
        ("😀", "😀😀", "😀|", "😀"),
        ("é", "e", "«é»", "e"),
    ])
    func minimalReplacement(old: String, new: String, expectedRange: String, expectedText: String) throws {
        let replacement = try #require(MarkdownEditing.minimalReplacement(from: old, to: new))
        #expect(EditMarkup.render(TextEdit(text: old, selection: replacement.range)) == expectedRange)
        #expect(replacement.text == expectedText)
    }

    @Test(arguments: ["", "abc", "😀"])
    func minimalReplacementOfSameTextIsNil(text: String) {
        #expect(MarkdownEditing.minimalReplacement(from: text, to: text) == nil)
    }
}
