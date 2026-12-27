import AppKit
import BarNotesCore

extension NSAttributedString.Key {
    /// Marks a task's `[ ]` or `[x]`; the value is whether it is checked. A `TaskCheckbox`
    /// is drawn there, and the characters themselves are clear.
    static let taskCheckbox = Self("BarNotes.taskCheckbox")
}

/// The checkbox drawn over a task's clear `[ ]` or `[x]`. This is the only place that
/// reserves its room, places it, draws it and finds it under a click, so what the user
/// sees is what a click toggles. Core says which characters it covers.
///
/// It needs the TextKit 1 layout manager, which `MarkdownEditor` asks for.
@MainActor
struct TaskCheckbox {
    /// The `[ ]` or `[x]` in the text.
    let range: NSRange
    let isChecked: Bool
    /// The drawn box, in the text view's coordinates.
    let rect: NSRect

    // MARK: Reserving room

    /// The width a checkbox and the gap after it take, whatever `[ ]` or `[x]` measures.
    static func advance(fontSize: CGFloat) -> CGFloat { fontSize * 1.4 }

    /// Hides the `- [ ] ` of a task line that starts at `lineStart` and leaves room for the
    /// checkbox. The dash takes no width, so the box sits on the brackets.
    static func reserveRoom(for line: MarkdownLine, at lineStart: Int, font: NSFont, in storage: NSTextStorage) {
        guard case .task(let checked) = line.block, let columns = line.checkboxColumns else { return }
        let marker = NSRange(location: lineStart + line.indent, length: line.marker.utf16.count)
        let box = NSRange(location: lineStart + columns.location, length: columns.length)
        let dash = NSRange(location: marker.location, length: box.location - marker.location)
        storage.addAttribute(.foregroundColor, value: NSColor.clear, range: marker)
        storage.addAttribute(.font, value: NSFont.systemFont(ofSize: 0.01), range: dash)
        storage.addAttribute(.taskCheckbox, value: checked, range: box)
        let natural = ((storage.string as NSString).substring(with: box) as NSString).size(withAttributes: [.font: font]).width
        storage.addAttribute(.kern, value: advance(fontSize: font.pointSize) - natural,
                             range: NSRange(location: NSMaxRange(box) - 1, length: 1))
    }

    // MARK: Placing

    /// The checkboxes whose drawn box touches `rect`.
    static func touching(_ rect: NSRect, in textView: NSTextView) -> [TaskCheckbox] {
        guard let storage = textView.textStorage, let layout = textView.layoutManager,
              let container = textView.textContainer else { return [] }
        let origin = textView.textContainerOrigin
        // Whole paragraphs, because `rect` may begin inside a `[ ]` or right of it, and a
        // part of the brackets would place the box wrongly.
        let glyphs = layout.glyphRange(forBoundingRect: rect.offsetBy(dx: -origin.x, dy: -origin.y), in: container)
        let characters = layout.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)
        let paragraphs = (storage.string as NSString).paragraphRange(for: characters)

        var boxes: [TaskCheckbox] = []
        storage.enumerateAttribute(.taskCheckbox, in: paragraphs) { value, range, _ in
            guard let checked = value as? Bool,
                  let font = storage.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont else { return }
            let glyph = layout.glyphIndexForCharacter(at: range.location)
            let line = layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil)
            let position = layout.location(forGlyphAt: glyph)
            let side = (font.pointSize * 16 / 15).rounded()
            let middle = origin.y + line.minY + position.y - font.capHeight / 2
            let box = NSRect(x: origin.x + line.minX + position.x, y: (middle - side / 2).rounded(),
                             width: side, height: side)
            if box.intersects(rect) { boxes.append(TaskCheckbox(range: range, isChecked: checked, rect: box)) }
        }
        return boxes
    }

    /// The checkbox whose drawn box holds `point`.
    static func at(_ point: NSPoint, in textView: NSTextView) -> TaskCheckbox? {
        touching(NSRect(origin: point, size: NSSize(width: 1, height: 1)), in: textView)
            .first { $0.rect.contains(point) }
    }

    // MARK: Drawing

    func draw() {
        let radius = rect.width * 0.28
        if isChecked {
            NSColor.controlAccentColor.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            // The view is flipped, so y grows downwards.
            let tick = NSBezierPath()
            tick.move(to: NSPoint(x: rect.minX + rect.width * 0.30, y: rect.minY + rect.height * 0.53))
            tick.line(to: NSPoint(x: rect.minX + rect.width * 0.44, y: rect.minY + rect.height * 0.67))
            tick.line(to: NSPoint(x: rect.minX + rect.width * 0.70, y: rect.minY + rect.height * 0.33))
            tick.lineWidth = rect.width * 0.11
            tick.lineCapStyle = .round
            tick.lineJoinStyle = .round
            NSColor.white.setStroke()
            tick.stroke()
        } else {
            let isDark = NSAppearance.currentDrawing().bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let path = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: radius, yRadius: radius)
            NSColor.white.withAlphaComponent(isDark ? 0.12 : 0.55).setFill()
            path.fill()
            NSColor.labelColor.withAlphaComponent(isDark ? 0.4 : 0.3).setStroke()
            path.stroke()
        }
    }
}
