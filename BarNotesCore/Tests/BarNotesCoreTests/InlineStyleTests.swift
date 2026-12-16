import Testing
@testable import BarNotesCore

@Suite struct InlineStyleTests {
    @Test(arguments: [
        ("«hello» world", "**«hello»** world"),
        ("**«hello»** world", "«hello» world"),
        ("hel|lo world", "**hel|lo** world"),
        ("**hel|lo** world", "hel|lo world"),
        ("hello |world", "hello **|world**"),
        ("hello world |", "hello world **|**"),
        ("«**hello**» world", "«hello» world"),
        ("*«hello»*", "***«hello»***"),
        ("***«hello»***", "*«hello»*"),
    ])
    func toggleBold(input: String, expected: String) {
        let result = MarkdownEditing.toggleBold(EditMarkup.parse(input))
        #expect(EditMarkup.render(result) == expected)
    }

    @Test(arguments: [
        ("«hello» world", "*«hello»* world"),
        ("*«hello»* world", "«hello» world"),
        ("hel|lo world", "*hel|lo* world"),
        ("*hel|lo* world", "hel|lo world"),
        ("**«hello»**", "***«hello»***"),
        ("***«hello»***", "**«hello»**"),
        ("hello world |", "hello world *|*"),
    ])
    func toggleItalic(input: String, expected: String) {
        let result = MarkdownEditing.toggleItalic(EditMarkup.parse(input))
        #expect(EditMarkup.render(result) == expected)
    }
}
