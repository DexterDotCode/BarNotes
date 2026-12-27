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
        ("«a\n# b»", 1, "# «a\n# b»"),
        ("«# a\n\n# b»", 1, "«# a\n# \n# b»"),
        ("«# a\n»b", 1, "«a\n»b"),
        ("«# a\n# b»", 1, "«a\nb»"),
        ("#### a|", 1, "# #### a|"),
    ])
    func toggleHeadingStyle(input: String, level: Int, expected: String) {
        let result = MarkdownEditing.toggleBlockStyle(level == 0 ? .body : .heading(level), EditMarkup.parse(input))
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
    func toggleListStyle(input: String, kind: MarkdownEditing.ListKind, expected: String) {
        let result = MarkdownEditing.toggleBlockStyle(.list(kind), EditMarkup.parse(input))
        #expect(EditMarkup.render(result) == expected)
    }

    @Test(arguments: [
        ("|", MarkdownEditing.BlockStyle.body),
        ("a\n|", .body),
        ("a|\n# b", .body),
        ("a\n# b|", .heading(1)),
        ("«a\n\nb»", .body),
        ("«## a\n## b»", .heading(2)),
        ("#### a|", .body),
        ("«- a\n  * b»", .list(.bullet)),
        ("«1. a\n2. b»", .list(.numbered)),
        ("«- [ ] a\n- [x] b»", .list(.task)),
        // A selection that ends at the start of a line does not include it.
        ("«# a\n»b", .heading(1)),
        ("# a«\n»b", .heading(1)),
        // Mixed.
        ("«# a\nb»", nil),
        ("«a\n# b»", nil),
        ("# a«\nb»", nil),
        ("«# a\n## b»", nil),
        ("«# a\n\n# b»", nil),
        ("«- a\n1. b»", nil),
        ("«- a\n- [ ] b»", nil),
    ] as [(String, MarkdownEditing.BlockStyle?)])
    func blockStyle(input: String, expected: MarkdownEditing.BlockStyle?) {
        #expect(MarkdownEditing.blockStyle(of: EditMarkup.parse(input)) == expected)
    }

    @Test(arguments: [
        // One style.
        ("hel|lo", MarkdownEditing.BlockStyle.heading(1), "# hel|lo"),
        ("# hel|lo", .heading(1), "# hel|lo"),
        ("«# a\n# b»", .heading(1), "«# a\n# b»"),
        ("«## a\n## b»", .heading(1), "«# a\n# b»"),
        ("«# a\n»b", .heading(2), "«## a\n»b"),
        ("|", .heading(1), "# |"),
        ("|", .body, "|"),
        ("«# a\n# b»", .body, "«a\nb»"),
        ("«- a\n- b»", .body, "«a\nb»"),
        ("- [x] a|", .body, "a|"),
        ("- a|", .list(.bullet), "- a|"),
        ("«3. a\n4. b»", .list(.numbered), "«3. a\n4. b»"),
        // Mixed.
        ("«# a\nb»", .heading(1), "«# a\n# b»"),
        ("«a\n# b»", .body, "«a\nb»"),
        ("«# a\n\n- b»", .body, "«a\n\nb»"),
        ("«# a\n\n# b»", .heading(1), "«# a\n# \n# b»"),
        ("«- [x] a\nb»", .list(.task), "«- [x] a\n- [ ] b»"),
    ])
    func setBlockStyle(input: String, style: MarkdownEditing.BlockStyle, expected: String) {
        let result = MarkdownEditing.setBlockStyle(style, EditMarkup.parse(input))
        #expect(EditMarkup.render(result) == expected)
    }
}
