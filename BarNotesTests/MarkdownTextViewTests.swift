import AppKit
import Testing
@testable import BarNotes

/// What each command does to a text view that is in no window. The edits themselves are
/// tested in BarNotesCore; these check that every command reaches the right one.
@MainActor
@Suite struct MarkdownTextViewTests {
    private let textView = MarkdownTextView(usingTextLayoutManager: false)

    /// Shows `text` with the caret at `caret`, or at its end.
    private func show(_ text: String, caret: Int? = nil) {
        textView.string = text
        textView.setSelectedRange(NSRange(location: caret ?? text.utf16.count, length: 0))
    }

    @Test(arguments: [
        (Command.bold, "word", "**word**"),
        (.italic, "word", "*word*"),
        (.heading1, "a", "# a"),
        (.heading2, "a", "## a"),
        (.heading3, "a", "### a"),
        (.body, "## a", "a"),
        (.bulletedList, "a", "- a"),
        (.numberedList, "a", "1. a"),
        (.taskList, "a", "- [ ] a"),
        (.moveLineUp, "a\nb", "b\na"),
    ])
    func anEditingCommandChangesTheText(command: Command, text: String, expected: String) {
        show(text)
        textView.perform(command)
        #expect(textView.string == expected)
    }

    @Test func moveLineDownSwapsWithTheLineBelow() {
        show("a\nb", caret: 0)
        textView.perform(.moveLineDown)
        #expect(textView.string == "b\na")
    }

    /// Unlike the other block styles, Body does not toggle.
    @Test func bodyOnBodyTextChangesNothing() {
        show("a")
        textView.perform(.body)
        #expect(textView.string == "a")
    }

    @Test(arguments: [(Command.textSizeUp, 1), (.textSizeDown, -1)])
    func textSizeCommandsReportAStepAndLeaveTheText(command: Command, step: Int) {
        var steps: [Int] = []
        textView.onFontSizeStep = { steps.append($0) }
        show("a")
        textView.perform(command)
        #expect(steps == [step])
        #expect(textView.string == "a")
    }

    @Test(arguments: [("see https://example.com/x", ["https://example.com/x"]), ("no link", [])])
    func openLinkOpensOnlyALinkAtTheCaret(text: String, expected: [String]) {
        var opened: [String] = []
        textView.openURL = { opened.append($0.absoluteString) }
        show(text)
        textView.perform(.openLink)
        #expect(opened == expected)
        #expect(textView.string == text)
    }

    @Test(arguments: Command.allCases.filter { $0.scope == .panel })
    func panelCommandsAreIgnored(command: Command) {
        var effects = 0
        textView.onFontSizeStep = { _ in effects += 1 }
        textView.openURL = { _ in effects += 1 }
        let text = "a\nsee https://example.com"
        show(text)
        textView.perform(command)
        #expect(textView.string == text)
        #expect(textView.selectedRange() == NSRange(location: text.utf16.count, length: 0))
        #expect(effects == 0)
    }
}
