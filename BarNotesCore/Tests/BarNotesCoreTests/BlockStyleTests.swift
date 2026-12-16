import Testing
@testable import BarNotesCore

@Suite struct BlockStyleTests {
    @Test(arguments: [
        ("hel|lo", 1, "# hel|lo"),
        ("# hel|lo", 1, "hel|lo"),
        ("## hel|lo", 1, "# hel|lo"),
        ("# hel|lo", 0, "hel|lo"),
        ("hel|lo", 0, "hel|lo"),
        ("hel|lo", 3, "### hel|lo"),
        ("- it|em", 2, "## it|em"),
        ("|", 1, "# |"),
        ("a|\nb", 1, "# a|\nb"),
        ("a\n|b", 1, "a\n# |b"),
        ("«a\nb»", 2, "## «a\n## b»"),
        ("«# a\nb»", 1, "«# a\n# b»"),
        ("«# a\n# b»", 1, "«a\nb»"),
        ("#### a|", 1, "# #### a|"),
    ])
    func setHeading(input: String, level: Int, expected: String) {
        let result = MarkdownEditing.setHeading(level, EditMarkup.parse(input))
        #expect(EditMarkup.render(result) == expected)
    }

    @Test(arguments: [
        ("a|", MarkdownEditing.ListKind.bullet, "- a|"),
        ("- a|", .bullet, "a|"),
        ("* a|", .bullet, "a|"),
        ("1. a|", .bullet, "- a|"),
        ("# a|", .bullet, "- a|"),
        ("  a|", .bullet, "  - a|"),
        ("- [ ] a|", .bullet, "- a|"),
        ("«- a\nb»", .bullet, "«- a\n- b»"),
        ("«a\nb\nc»", .numbered, "1. «a\n2. b\n3. c»"),
        ("«1. a\n2. b»", .numbered, "«a\nb»"),
        ("- a|", .numbered, "1. a|"),
        ("a|", .task, "- [ ] a|"),
        ("- [x] a|", .task, "a|"),
        ("- [ ] a|", .task, "a|"),
        ("- a|", .task, "- [ ] a|"),
        ("|", .bullet, "- |"),
    ])
    func toggleList(input: String, kind: MarkdownEditing.ListKind, expected: String) {
        let result = MarkdownEditing.toggleList(kind, EditMarkup.parse(input))
        #expect(EditMarkup.render(result) == expected)
    }
}
