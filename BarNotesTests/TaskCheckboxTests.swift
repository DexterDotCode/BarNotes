import AppKit
import Testing
@testable import BarNotes

/// Geometry and hit-testing on a text view that is in no window.
@MainActor
@Suite struct TaskCheckboxTests {
    private func textView(_ text: String, width: CGFloat = 400) -> MarkdownTextView {
        let view = MarkdownTextView(usingTextLayoutManager: false)
        view.frame = NSRect(x: 0, y: 0, width: width, height: 400)
        view.textContainerInset = NSSize(width: 7, height: 2)
        show(text, in: view)
        return view
    }

    private func show(_ text: String, in view: MarkdownTextView) {
        view.string = text
        MarkdownStyler(typography: NoteTypography(fontSize: 15, design: .system), textColor: .black).apply(to: view.textStorage!)
    }

    /// Every box, asked for with a large area because the view shrinks to its text only
    /// as that is laid out.
    private func boxes(_ view: MarkdownTextView) -> [TaskCheckbox] {
        TaskCheckbox.touching(NSRect(x: 0, y: 0, width: 1000, height: 1000), in: view)
    }

    /// The left edge of a character, in the view's coordinates.
    private func x(ofCharacter index: Int, in view: MarkdownTextView) -> CGFloat {
        let layout = view.layoutManager!
        let glyph = layout.glyphIndexForCharacter(at: index)
        return view.textContainerOrigin.x + layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil).minX
            + layout.location(forGlyphAt: glyph).x
    }

    @Test(arguments: [("- [ ] milk", 2, false), ("- [x] milk", 2, true), ("- [X] milk", 2, true), ("    - [x] milk", 6, true)])
    func aBoxSitsOnTheBracketsAndEndsBeforeTheText(text: String, bracket: Int, checked: Bool) throws {
        let view = textView(text)
        try #require(boxes(view).count == 1)
        let box = boxes(view)[0]
        #expect(box.range == NSRange(location: bracket, length: 3))
        #expect(box.isChecked == checked)
        #expect(box.rect.size == NSSize(width: 16, height: 16))
        #expect(abs(box.rect.minX - x(ofCharacter: bracket, in: view)) < 0.01)
        #expect(box.rect.maxX < x(ofCharacter: bracket + 4, in: view))
    }

    @Test func anIndentedBoxMovesRightByItsIndent() throws {
        let found = boxes(textView("- [ ] a\n  - [ ] b\nplain [ ] text\n- [x] c"))
        try #require(found.map(\.range.location) == [2, 12, 35])
        #expect(found[1].rect.minX > found[0].rect.minX)
        #expect(found[2].rect.minX == found[0].rect.minX)
        #expect(found[0].rect.maxY < found[1].rect.minY)
    }

    /// A redraw may start anywhere, also inside the brackets.
    @Test(arguments: ["- [ ] milk", "    - [x] milk"])
    func aPartialRedrawKeepsTheBoxInPlace(text: String) throws {
        let view = textView(text)
        let whole = try #require(boxes(view).first)
        for offset in stride(from: 0.5, to: whole.rect.width, by: 1) {
            let dirty = NSRect(x: whole.rect.minX + offset, y: 0, width: 200, height: 40)
            let part = TaskCheckbox.touching(dirty, in: view)
            #expect(part.map(\.rect) == [whole.rect])
            #expect(part.map(\.range) == [whole.range])
        }
    }

    @Test(arguments: ["- [ ] milk", "    - [ ] milk"])
    func onlyAClickInsideTheBoxTogglesTheTask(text: String) throws {
        let view = textView(text)
        let length = text.utf16.count
        let box = try #require(boxes(view).first).rect
        let end = x(ofCharacter: length - 1, in: view)
        let outside = [NSPoint(x: box.minX - 1, y: box.midY), NSPoint(x: 1, y: box.midY),
                       NSPoint(x: box.maxX + 1, y: box.midY), NSPoint(x: box.midX, y: box.minY - 1),
                       NSPoint(x: box.midX, y: box.maxY + 1), NSPoint(x: end + 100, y: box.midY),
                       NSPoint(x: box.midX, y: 300)]
        for point in outside {
            #expect(!view.toggleTask(at: point), "\(point)")
            #expect(view.string == text)
        }

        let inside = [NSPoint(x: box.midX, y: box.midY), NSPoint(x: box.minX + 0.5, y: box.minY + 0.5),
                      NSPoint(x: box.maxX - 0.5, y: box.maxY - 0.5)]
        for point in inside {
            show(text, in: view)
            view.setSelectedRange(NSRange(location: length, length: 0))
            #expect(view.toggleTask(at: point), "\(point)")
            #expect(view.string == text.replacingOccurrences(of: "[ ]", with: "[x]"))
            #expect(view.selectedRange() == NSRange(location: length, length: 0))
        }
    }

    /// The box is on the first line only, however far the task wraps.
    @Test func aClickOnAWrappedLineDoesNotToggle() throws {
        let view = textView("- [ ] " + String(repeating: "word ", count: 30), width: 150)
        let box = try #require(boxes(view).first).rect
        #expect(!view.toggleTask(at: NSPoint(x: box.midX, y: box.maxY + 20)))
        #expect(view.toggleTask(at: NSPoint(x: box.midX, y: box.midY)))
    }
}
