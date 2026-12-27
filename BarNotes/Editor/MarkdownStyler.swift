import AppKit
import BarNotesCore

extension NSAttributedString.Key {
    /// Marks a heading's `# `, which shows only while the bars do.
    static let headingMarker = Self("BarNotes.headingMarker")
}

/// Applies live Markdown styling to a text storage: scaled headings with hanging markers,
/// bold and italic, dimmed markers, checkboxes, struck-through finished tasks and tinted
/// links. It only changes attributes, never the text.
@MainActor
struct MarkdownStyler {
    let typography: NoteTypography
    let textColor: NSColor
    let showsHeadingMarkers: Bool
    private let muted: NSColor
    /// For markers that stay visible but should not draw the eye.
    private let dimmed: NSColor

    init(typography: NoteTypography, textColor: NSColor = .labelColor, showsHeadingMarkers: Bool = true) {
        self.typography = typography
        self.textColor = textColor
        self.showsHeadingMarkers = showsHeadingMarkers
        muted = Self.faded(textColor, to: 0.65)
        dimmed = Self.faded(textColor, to: 0.45)
    }

    /// `withAlphaComponent` fixes a system colour to the appearance of the moment, so the
    /// alpha is applied each time the colour is drawn, and follows light and dark mode.
    nonisolated private static func faded(_ color: NSColor, to alpha: CGFloat) -> NSColor {
        NSColor(name: nil) { appearance in
            var faded = color
            appearance.performAsCurrentDrawingAppearance { faded = color.withAlphaComponent(alpha) }
            return faded
        }
    }

    private var fontSize: CGFloat { typography.fontSize }

    /// The margin left of the text, where heading markers hang.
    private var gutter: CGFloat { fontSize * 1.2 }

    private var headingMarkerColor: NSColor { showsHeadingMarkers ? dimmed : .clear }

    var baseFont: NSFont { typography.bodyFont() }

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
            storage.addAttribute(.font, value: typography.font(for: line.block), range: contentRange)
            if level == 3 { storage.addAttribute(.foregroundColor, value: muted, range: contentRange) }
            // The marker shrinks to fit the margin, so every heading lines up with the text.
            let natural = width(line.marker, baseFont)
            let markerFont = typography.bodyFont(scale: min(1, gutter / natural))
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
            TaskCheckbox.reserveRoom(for: line, at: range.location, font: baseFont, in: storage)
            let hanging = indent + TaskCheckbox.advance(fontSize: fontSize) + width(" ", baseFont)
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
                storage.addAttribute(.foregroundColor, value: dimmed, range: marker)
            }
        }
    }
}
