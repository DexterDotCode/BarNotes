import AppKit
import Testing
@testable import BarNotes

/// The text style menu over a real text view: what it checks and what choosing does.
@MainActor
@Suite struct TextStyleMenuTests {
    private let textView = MarkdownTextView(frame: NSRect(x: 0, y: 0, width: 300, height: 200))
    private let controller = EditorController()

    private func select(all text: String) {
        controller.textView = textView
        textView.string = text
        textView.setSelectedRange(NSRange(location: 0, length: (text as NSString).length))
    }

    private var checked: [String] {
        BarMenu.textStyle(controller: controller).items.filter { $0.state == .on }.map(\.title)
    }

    @Test(arguments: [
        ("# a\n# b", [Command.heading1.label]),
        ("a\nb", [Command.body.label]),
        ("# a\nb", []),
        ("a\n# b", []),
        ("- a\n- b", []),
    ])
    func checkmark(text: String, expected: [String]) {
        select(all: text)
        #expect(checked == expected)
    }

    @Test(arguments: [
        ("# a\nb", Command.heading1, "# a\n# b"),
        ("a\n# b", .body, "a\nb"),
        ("# a\n# b", .heading1, "# a\n# b"),
    ])
    func choosingSetsEverySelectedLine(text: String, command: Command, expected: String) throws {
        select(all: text)
        let menu = BarMenu.textStyle(controller: controller)
        menu.performActionForItem(at: try #require(menu.items.firstIndex { $0.title == command.label }))
        #expect(textView.string == expected)
    }

    @Test func theShortcutTurnsAStyleOffOnlyWhenEveryLineHasIt() {
        select(all: "# a\nb")
        controller.perform(.heading1)
        #expect(textView.string == "# a\n# b")
        controller.perform(.heading1)
        #expect(textView.string == "a\nb")
    }
}
