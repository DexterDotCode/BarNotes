import AppKit
import Testing
@testable import BarNotes

/// The items of the bar menus. `TextStyleMenuTests` covers the checkmark and mixed selections.
@MainActor
@Suite struct BarMenuTests {
    @Test(arguments: [("Copy", "markdown"), ("Copy as plain text", "plain text")])
    func eachCopyItemRunsItsOwnCopy(title: String, expected: String) throws {
        var copied: [String] = []
        let menu = BarMenu.copy(markdown: { copied.append("markdown") }, plainText: { copied.append("plain text") })
        #expect(menu.items.count == 2)
        menu.performActionForItem(at: try #require(menu.items.firstIndex { $0.title == title }))
        #expect(copied == [expected])
    }

    @Test(arguments: [
        (0, Command.heading1, "# a"),
        (1, .heading2, "## a"),
        (2, .heading3, "### a"),
        (3, .body, "a"),
    ])
    func eachTextStyleItemShowsItsShortcutAndSetsItsStyle(index: Int, command: Command, expected: String) throws {
        let textView = MarkdownTextView(usingTextLayoutManager: false)
        let controller = EditorController()
        controller.textView = textView
        textView.string = "- a"

        let menu = BarMenu.textStyle(controller: controller)
        try #require(menu.items.count == 4)
        let item = menu.items[index]
        #expect(item.title == command.label)
        #expect(item.keyEquivalent == String(command.key))
        #expect(item.keyEquivalentModifierMask == command.modifiers)
        menu.performActionForItem(at: index)
        #expect(textView.string == expected)
    }
}
