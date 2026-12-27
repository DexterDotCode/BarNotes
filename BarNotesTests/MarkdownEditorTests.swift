import AppKit
import Testing
@testable import BarNotes

/// The editor's "show this state" step, on a text view without SwiftUI.
@MainActor
@Suite(.timeLimit(.minutes(1))) struct MarkdownEditorTests {
    private let coordinator = MarkdownEditor.Coordinator()
    private var textView: MarkdownTextView { coordinator.textView }

    private var state = MarkdownEditor.State(noteID: UUID(), text: "# Title\nbody",
                                             typography: NoteTypography(fontSize: 15, design: .system))

    /// Restyling sets every attribute again, so a mark left on the text survives only
    /// while the note is not restyled.
    private static let mark = NSAttributedString.Key("MarkdownEditorTests.mark")

    private func markText() {
        textView.textStorage?.addAttribute(Self.mark, value: true, range: NSRange(location: 0, length: 1))
    }

    private var wasRestyled: Bool { textView.textStorage?.attribute(Self.mark, at: 0, effectiveRange: nil) == nil }

    private func attribute<T>(_ key: NSAttributedString.Key, at index: Int) -> T? {
        textView.textStorage?.attribute(key, at: index, effectiveRange: nil) as? T
    }

    @Test func theFirstStateLoadsAndStylesTheNote() {
        coordinator.show(state)
        #expect(textView.string == "# Title\nbody")
        #expect(attribute(.font, at: 2) == state.typography.font(for: .heading(1)))
        #expect(attribute(.font, at: 8) == state.typography.font(for: .body))
        #expect(textView.undoManager?.canUndo == false)
    }

    @Test func theSameStateDoesNotRestyle() {
        coordinator.show(state)
        markText()
        coordinator.show(state)
        #expect(!wasRestyled)
    }

    @Test mutating func aNewLookRestyles() {
        coordinator.show(state)
        markText()
        state.typography = NoteTypography(fontSize: 20, design: .serif)
        coordinator.show(state)
        #expect(wasRestyled)
        #expect(attribute(.font, at: 8) == state.typography.font(for: .body))
        #expect(textView.typingAttributes[.font] as? NSFont == state.typography.font(for: .body))
    }

    @Test mutating func headingMarkersRecolorWithoutRestyling() {
        coordinator.show(state)
        markText()
        state.showsHeadingMarkers = false
        coordinator.show(state)
        #expect(attribute(.foregroundColor, at: 0) == NSColor.clear)
        state.showsHeadingMarkers = true
        coordinator.show(state)
        #expect(attribute(.foregroundColor, at: 0) != NSColor.clear)
        #expect(!wasRestyled)
    }

    @Test mutating func typingReportsTheTextRestylesAndKeepsUndo() {
        var reported: [String] = []
        coordinator.onTextChange = { reported.append($0) }
        coordinator.show(state)
        textView.setSelectedRange(NSRange(location: 8, length: 0))
        textView.insertText("- ", replacementRange: textView.selectedRange())
        #expect(reported == ["# Title\n- body"])
        let style: NSParagraphStyle? = attribute(.paragraphStyle, at: 8)
        #expect(style?.headIndent != style?.firstLineHeadIndent)

        markText()
        state.text = "# Title\n- body"
        coordinator.show(state)
        #expect(!wasRestyled)
        #expect(textView.undoManager?.canUndo == true)
    }

    @Test mutating func newTextInTheSameNoteIsAnUndoableEdit() {
        coordinator.show(state)
        textView.setSelectedRange(NSRange(location: 12, length: 0))
        state.text = "# Title"
        coordinator.show(state)
        #expect(textView.string == "# Title")
        #expect(textView.selectedRange() == NSRange(location: 7, length: 0))
        #expect(textView.undoManager?.canUndo == true)
        textView.undoManager?.undo()
        #expect(textView.string == "# Title\nbody")
    }

    /// Also when both notes hold the same text.
    @Test(arguments: ["# Title\nbodytyped", "other"])
    mutating func anotherNoteClearsUndo(text: String) {
        coordinator.show(state)
        textView.setSelectedRange(NSRange(location: 12, length: 0))
        textView.insertText("typed", replacementRange: textView.selectedRange())
        #expect(textView.undoManager?.canUndo == true)
        state.noteID = UUID()
        state.text = text
        coordinator.show(state)
        #expect(textView.string == text)
        #expect(textView.undoManager?.canUndo == false)
    }

    @Test mutating func anotherNoteStartsAtItsTop() throws {
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 300, height: 200))
        scroll.automaticallyAdjustsContentInsets = false
        scroll.contentInsets = NSEdgeInsets(top: 56, left: 0, bottom: 56, right: 0)
        textView.frame = scroll.bounds
        scroll.documentView = textView
        state.text = String(repeating: "line\n", count: 100)
        coordinator.show(state)
        textView.scrollToEndOfDocument(nil)
        try #require(scroll.contentView.bounds.minY > 0)

        coordinator.show(state)
        #expect(scroll.contentView.bounds.minY > 0)
        state.noteID = UUID()
        coordinator.show(state)
        #expect(scroll.contentView.bounds.minY == -56)
    }

    @Test mutating func onlyANewFocusRequestMovesFocusToTheText() async {
        let window = NSWindow(contentRect: NSRect(x: -10_000, y: -10_000, width: 300, height: 200),
                              styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView?.addSubview(textView)
        defer { window.close() }
        /// Focus moves in the next turn of the main queue, which this waits out.
        func nextTurn() async {
            await withCheckedContinuation { done in DispatchQueue.main.async { done.resume() } }
        }
        window.makeFirstResponder(nil)
        coordinator.show(state)
        await nextTurn()
        #expect(window.firstResponder !== textView)

        state.focusRequest = 1
        coordinator.show(state)
        await nextTurn()
        #expect(window.firstResponder === textView)

        window.makeFirstResponder(nil)
        coordinator.show(state)
        await nextTurn()
        #expect(window.firstResponder !== textView)
    }
}
