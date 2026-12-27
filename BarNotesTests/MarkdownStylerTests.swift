import AppKit
import Testing
@testable import BarNotes

@MainActor
@Suite struct MarkdownStylerTests {
    private func styled(_ text: String, showsHeadingMarkers: Bool = true) -> NSTextStorage {
        let storage = NSTextStorage(string: text)
        styler(showsHeadingMarkers).apply(to: storage)
        return storage
    }

    private func styler(_ showsHeadingMarkers: Bool) -> MarkdownStyler {
        MarkdownStyler(typography: NoteTypography(fontSize: 15, design: .system), textColor: .black, showsHeadingMarkers: showsHeadingMarkers)
    }

    private func color(_ storage: NSTextStorage, at index: Int) -> NSColor? {
        storage.attribute(.foregroundColor, at: index, effectiveRange: nil) as? NSColor
    }

    @Test(arguments: [("- [ ] milk", false), ("- [x] milk", true)])
    func taskBracketsAreClearAndMarkedForTheCheckbox(text: String, checked: Bool) {
        let storage = styled(text)
        var range = NSRange()
        let whole = NSRange(location: 0, length: storage.length)
        #expect(storage.attribute(.taskCheckbox, at: 2, longestEffectiveRange: &range, in: whole) as? Bool == checked)
        #expect(range == NSRange(location: 2, length: 3))
        #expect(color(storage, at: 2) == .clear)
        #expect(storage.attribute(.taskCheckbox, at: 6, effectiveRange: nil) == nil)
    }

    /// Checking a task must not shift its text.
    @Test func checkedAndUncheckedTasksTakeTheSameWidth() {
        let open = styled("- [ ] milk").attributedSubstring(from: NSRange(location: 0, length: 6)).size().width
        let done = styled("- [x] milk").attributedSubstring(from: NSRange(location: 0, length: 6)).size().width
        #expect(abs(open - done) < 0.5)
    }

    @Test func headingMarkersHideAndShowWithoutTouchingOtherText() {
        let storage = styled("# Title\nbody", showsHeadingMarkers: false)
        let title = color(storage, at: 2), body = color(storage, at: 9)
        #expect(color(storage, at: 0) == .clear)

        styler(true).updateHeadingMarkers(in: storage)
        #expect(color(storage, at: 0) != .clear)
        #expect(color(storage, at: 2) == title)
        #expect(color(storage, at: 9) == body)
        #expect(storage.string == "# Title\nbody")
    }
}
