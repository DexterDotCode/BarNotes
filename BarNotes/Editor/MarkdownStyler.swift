import AppKit
import BarNotesCore

extension NSAttributedString.Key {
    /// Marks a heading's `# `, which shows only while the bars do.
    static let headingMarker = Self("BarNotes.headingMarker")
    /// Marks a task's `[ ]` or `[x]`; the value is whether it is checked. The text view
    /// draws a checkbox there, and the characters themselves are clear.
    static let taskCheckbox = Self("BarNotes.taskCheckbox")
}

/// Applies live Markdown styling to a text storage: scaled headings with hanging markers,
/// bold and italic, dimmed markers, checkboxes, struck-through finished tasks and tinted
/// links. It only changes attributes, never the text.
@MainActor
struct MarkdownStyler {
    var fontSize: CGFloat
    var design: NSFontDescriptor.SystemDesign?
    var textColor: NSColor
    var showsHeadingMarkers = true

    /// Heading 3 is a small muted label, smaller than body text.
    private static let headings: [(scale: CGFloat, weight: NSFont.Weight)] =
        [(22 / 15, .bold), (18 / 15, .semibold), (13 / 15, .semibold)]

    /// The margin left of the text, where heading markers hang.
    private var gutter: CGFloat { fontSize * 1.2 }
    /// The width a checkbox and the gap after it take, whatever `[ ]` or `[x]` measures.
    private var checkboxAdvance: CGFloat { fontSize * 1.4 }

    private var muted: NSColor { textColor.withAlphaComponent(0.65) }
    private var headingMarkerColor: NSColor { showsHeadingMarkers ? textColor.withAlphaComponent(0.45) : .clear }

    private func font(size: CGFloat, weight: NSFont.Weight = .regular) -> NSFont {
        let font = NSFont.systemFont(ofSize: size, weight: weight)
        guard let design, let descriptor = font.fontDescriptor.withDesign(design) else { return font }
        return NSFont(descriptor: descriptor, size: size) ?? font
    }

    var baseFont: NSFont { font(size: fontSize) }

    var baseAttributes: [NSAttributedString.Key: Any] {
        [.font: baseFont, .foregroundColor: textColor, .paragraphStyle: paragraph()]
    }

    private func paragraph(firstLine: CGFloat? = nil, hanging: CGFloat = 0, before: CGFloat = 0) -> NSParagraphStyle {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = fontSize * 0.25
        paragraph.paragraphSpacing = fontSize * 0.3
        paragraph.paragraphSpacingBefore = before
        paragraph.firstLineHeadIndent = firstLine ?? gutter
        paragraph.headIndent = gutter + hanging
        return paragraph
    }

    private func width(_ text: String, _ font: NSFont) -> CGFloat {
        (text as NSString).size(withAttributes: [.font: font]).width
    }

    func apply(to storage: NSTextStorage) {
        let ns = storage.string as NSString
        let full = NSRange(location: 0, length: ns.length)
        storage.beginEditing()
        storage.setAttributes(baseAttributes, range: full)

        ns.enumerateSubstrings(in: full, options: [.byLines, .substringNotRequired]) { _, lineRange, enclosingRange, _ in
            style(line: MarkdownLine(ns.substring(with: lineRange)), at: lineRange, paragraph: enclosingRange, in: storage)
        }
        for link in MarkdownPattern.link.matches(in: storage.string, range: full) where link.url != nil {
            storage.addAttributes([.foregroundColor: NSColor.controlAccentColor,
                                   .underlineStyle: NSUnderlineStyle.single.rawValue], range: link.range)
        }
        storage.endEditing()
    }

    /// Shows or hides heading markers without styling the rest of the note again.
    func updateHeadingMarkers(in storage: NSTextStorage) {
        let full = NSRange(location: 0, length: storage.length)
        storage.beginEditing()
        storage.enumerateAttribute(.headingMarker, in: full) { value, range, _ in
            if value != nil { storage.addAttribute(.foregroundColor, value: headingMarkerColor, range: range) }
        }
        storage.endEditing()
    }

    private func style(line: MarkdownLine, at range: NSRange, paragraph paragraphRange: NSRange, in storage: NSTextStorage) {
        let markerRange = NSRange(location: range.location + line.indent, length: line.marker.utf16.count)
        let contentRange = NSRange(location: NSMaxRange(markerRange), length: line.content.utf16.count)
        let indent = width(String(repeating: " ", count: line.indent), baseFont)

        switch line.block {
        case .heading(let level):
            let heading = Self.headings[level - 1]
            storage.addAttribute(.font, value: font(size: fontSize * heading.scale, weight: heading.weight), range: contentRange)
            if level == 3 { storage.addAttribute(.foregroundColor, value: muted, range: contentRange) }
            // The marker shrinks to fit the margin, so every heading lines up with the text.
            let natural = width(line.marker, baseFont)
            let markerFont = font(size: fontSize * min(1, gutter / natural))
            storage.addAttributes([.font: markerFont, .foregroundColor: headingMarkerColor, .headingMarker: true],
                                  range: markerRange)
            let hang = max(0, gutter - indent - width(line.marker, markerFont))
            let before = range.location == 0 ? 0 : fontSize * 0.5
            storage.addAttribute(.paragraphStyle, value: paragraph(firstLine: hang, before: before), range: paragraphRange)
        case .bullet, .numbered:
            storage.addAttribute(.foregroundColor, value: muted, range: markerRange)
            storage.addAttribute(.paragraphStyle, value: paragraph(hanging: indent + width(line.marker, baseFont)),
                                 range: paragraphRange)
        case .task(let checked):
            styleTask(checked: checked, marker: markerRange, in: storage)
            let hanging = indent + checkboxAdvance + width(" ", baseFont)
            storage.addAttribute(.paragraphStyle, value: paragraph(hanging: hanging), range: paragraphRange)
            if checked {
                storage.addAttributes([.foregroundColor: muted,
                                       .strikethroughStyle: NSUnderlineStyle.single.rawValue], range: contentRange)
            }
        case .body:
            break
        }

        emphasize(MarkdownPattern.boldItalic, markers: 3, in: contentRange, storage, traits: [.boldFontMask, .italicFontMask])
        emphasize(MarkdownPattern.bold, markers: 2, in: contentRange, storage, traits: .boldFontMask)
        emphasize(MarkdownPattern.italic, markers: 1, in: contentRange, storage, traits: .italicFontMask)
    }

    /// Hides `- [ ] ` and leaves room for the checkbox. The dash takes no width, so the
    /// box sits on the brackets, which are what a click toggles.
    private func styleTask(checked: Bool, marker: NSRange, in storage: NSTextStorage) {
        let dash = NSRange(location: marker.location, length: 2)
        let box = NSRange(location: marker.location + 2, length: 3)
        storage.addAttribute(.foregroundColor, value: NSColor.clear, range: marker)
        storage.addAttribute(.font, value: NSFont.systemFont(ofSize: 0.01), range: dash)
        storage.addAttribute(.taskCheckbox, value: checked, range: box)
        let natural = width((storage.string as NSString).substring(with: box), baseFont)
        storage.addAttribute(.kern, value: checkboxAdvance - natural, range: NSRange(location: NSMaxRange(box) - 1, length: 1))
    }

    private func emphasize(_ regex: NSRegularExpression, markers: Int, in range: NSRange,
                           _ storage: NSTextStorage, traits: NSFontTraitMask) {
        for match in regex.matches(in: storage.string, range: range) {
            let whole = match.range
            let inner = NSRange(location: whole.location + markers, length: whole.length - 2 * markers)
            storage.enumerateAttribute(.font, in: inner) { value, subrange, _ in
                guard let font = value as? NSFont else { return }
                storage.addAttribute(.font, value: NSFontManager.shared.convert(font, toHaveTrait: traits), range: subrange)
            }
            for marker in [NSRange(location: whole.location, length: markers),
                           NSRange(location: NSMaxRange(whole) - markers, length: markers)] {
                storage.addAttribute(.foregroundColor, value: textColor.withAlphaComponent(0.45), range: marker)
            }
        }
    }
}
