import AppKit

/// Applies live Markdown styling to a text storage: scaled headings, bold and italic,
/// dimmed markers, struck-through finished tasks and tinted links. It only changes
/// attributes, never the text.
@MainActor
struct MarkdownStyler {
    var fontSize: CGFloat
    var design: NSFontDescriptor.SystemDesign?
    var textColor: NSColor

    static let headingScale: [CGFloat] = [1.6, 1.35, 1.15]
    static let lineSpacing: CGFloat = 5

    private var dimmed: NSColor { textColor.withAlphaComponent(0.4) }

    var baseFont: NSFont {
        let font = NSFont.systemFont(ofSize: fontSize)
        guard let design, let descriptor = font.fontDescriptor.withDesign(design) else { return font }
        return NSFont(descriptor: descriptor, size: fontSize) ?? font
    }

    var baseAttributes: [NSAttributedString.Key: Any] {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = Self.lineSpacing
        return [.font: baseFont, .foregroundColor: textColor, .paragraphStyle: paragraph]
    }

    func apply(to storage: NSTextStorage) {
        let ns = storage.string as NSString
        let full = NSRange(location: 0, length: ns.length)
        storage.beginEditing()
        storage.setAttributes(baseAttributes, range: full)

        ns.enumerateSubstrings(in: full, options: [.byLines, .substringNotRequired]) { _, lineRange, _, _ in
            style(line: MarkdownLine(ns.substring(with: lineRange)), at: lineRange, in: storage)
        }
        for link in Self.linkDetector.matches(in: storage.string, range: full) where link.url != nil {
            storage.addAttributes([.foregroundColor: NSColor.controlAccentColor,
                                   .underlineStyle: NSUnderlineStyle.single.rawValue], range: link.range)
        }
        storage.endEditing()
    }

    private func style(line: MarkdownLine, at range: NSRange, in storage: NSTextStorage) {
        let markerRange = NSRange(location: range.location + line.indent, length: line.marker.utf16.count)
        let contentRange = NSRange(location: NSMaxRange(markerRange), length: line.content.utf16.count)

        switch line.block {
        case .heading(let level):
            let font = NSFontManager.shared.convert(baseFont.withSize(fontSize * Self.headingScale[level - 1]), toHaveTrait: .boldFontMask)
            storage.addAttribute(.font, value: font, range: contentRange)
            storage.addAttribute(.foregroundColor, value: dimmed, range: markerRange)
        case .bullet, .numbered:
            storage.addAttribute(.foregroundColor, value: dimmed, range: markerRange)
        case .task(let checked):
            storage.addAttribute(.foregroundColor, value: dimmed, range: markerRange)
            if checked {
                storage.addAttributes([.foregroundColor: dimmed,
                                       .strikethroughStyle: NSUnderlineStyle.single.rawValue], range: contentRange)
            }
        case .body:
            break
        }

        emphasize(Self.boldItalic, markers: 3, in: contentRange, storage, traits: [.boldFontMask, .italicFontMask])
        emphasize(Self.bold, markers: 2, in: contentRange, storage, traits: .boldFontMask)
        emphasize(Self.italic, markers: 1, in: contentRange, storage, traits: .italicFontMask)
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

    // Patterns require non-space content next to the markers, so `* item` stays a bullet.
    private static let boldItalic = try! NSRegularExpression(pattern: #"\*\*\*(?=\S)(.+?)(?<=\S)\*\*\*"#)
    private static let bold = try! NSRegularExpression(pattern: #"\*\*(?=\S)(.+?)(?<=\S)\*\*"#)
    private static let italic = try! NSRegularExpression(pattern: #"(?<!\*)\*(?=[^\s*])(.+?)(?<=[^\s*])\*(?!\*)"#)
    static let linkDetector = try! NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
}
