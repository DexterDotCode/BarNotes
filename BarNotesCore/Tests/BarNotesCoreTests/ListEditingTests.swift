import Testing
@testable import BarNotesCore

@Suite struct ListEditingTests {
    private func render(_ edit: TextEdit?) -> String {
        edit.map(EditMarkup.render) ?? "nil"
    }

    @Test(arguments: [
        ("- a|", "- a\n- |"),
        ("- ab|c", "- ab\n- |c"),
        ("- a|\n- b", "- a\n- |\n- b"),
        ("- |", "|"),
        ("1. |", "|"),
        ("  - |", "|"),
        ("1. a|", "1. a\n2. |"),
        ("1. a|\n2. b", "1. a\n2. |\n3. b"),
        ("- [x] a|", "- [x] a\n- [ ] |"),
        ("- [ ] |", "|"),
        ("  - a|", "  - a\n  - |"),
        ("# a|", "nil"),
        ("a|", "nil"),
        ("- «a»", "nil"),
    ])
    func returnKey(input: String, expected: String) {
        #expect(render(MarkdownEditing.returnKey(EditMarkup.parse(input))) == expected)
    }

    @Test(arguments: [
        ("- a|", "  - a|"),
        ("|- a", "  |- a"),
        ("  - a|", "    - a|"),
        ("a|", "nil"),
        ("«- a\n- b»", "«  - a\n  - b»"),
        ("1. a\n2. b|", "1. a\n  1. b|"),
    ])
    func indent(input: String, expected: String) {
        #expect(render(MarkdownEditing.indent(EditMarkup.parse(input))) == expected)
    }

    @Test(arguments: [
        ("  - a|", "- a|"),
        ("- a|", "- a|"),
        (" - a|", "- a|"),
        ("a|", "nil"),
        ("«  - a\n  - b»", "«- a\n- b»"),
        ("1. a\n  1. b|\n2. c", "1. a\n2. b|\n3. c"),
    ])
    func outdent(input: String, expected: String) {
        #expect(render(MarkdownEditing.outdent(EditMarkup.parse(input))) == expected)
    }

    @Test(arguments: [
        ("1. a\n3. b|\n7. c", "1. a\n2. b|\n3. c"),
        ("2. a\n3. b", "1. a\n2. b|"),
        ("1. a\n  5. b\n  6. c\n2. d", "1. a\n  1. b\n  2. c\n2. d|"),
        ("1. a\nx\n5. b", "1. a\nx\n1. b|"),
        ("1. a\n\n5. b", "1. a\n\n1. b|"),
        ("9. a\n10. b|", "1. a\n2. b|"),
        ("- a\n5. b", "- a\n1. b|"),
    ])
    func renumbered(input: String, expected: String) {
        #expect(EditMarkup.render(MarkdownEditing.renumbered(EditMarkup.parse(input))) == expected)
    }

    @Test(arguments: [
        ("a|\nb", true, "b\na|"),
        ("a\nb|", false, "b|\na"),
        ("a|\nb", false, "a|\nb"),
        ("a\nb|", true, "a\nb|"),
        ("«a\nb»\nc", true, "c\n«a\nb»"),
        ("a|b\nc", true, "c\na|b"),
        ("1. a|\n2. b", true, "1. b\n2. a|"),
        ("x\n2. a|\n1. b", false, "1. a|\nx\n1. b"),
    ])
    func moveLines(input: String, down: Bool, expected: String) {
        let edit = EditMarkup.parse(input)
        let result = down ? MarkdownEditing.moveLinesDown(edit) : MarkdownEditing.moveLinesUp(edit)
        #expect(EditMarkup.render(result) == expected)
    }

    @Test(arguments: [
        ("- [ ] a|", "- [x] a|"),
        ("- [x] a|", "- [ ] a|"),
        ("- [X] a|", "- [ ] a|"),
        ("- a|", "nil"),
        ("a|", "nil"),
    ])
    func toggleTask(input: String, expected: String) {
        #expect(render(MarkdownEditing.toggleTask(EditMarkup.parse(input))) == expected)
    }
}
