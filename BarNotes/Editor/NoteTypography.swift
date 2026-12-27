import AppKit
import BarNotesCore

/// The font of each block of a note, for the text size and font the user chose. The
/// editor and the preview in Settings both take their fonts from here, so the scale is
/// defined once.
struct NoteTypography: Equatable {
    /// The size of body text, in points.
    var fontSize: CGFloat
    var design: FontDesign

    /// Heading 3 is a small muted label, smaller than body text.
    private static let headings: [(scale: CGFloat, weight: NSFont.Weight)] =
        [(22 / 15, .bold), (18 / 15, .semibold), (13 / 15, .semibold)]

    /// Every block but a heading uses the body font.
    func font(for block: MarkdownBlock) -> NSFont {
        guard case .heading(let level) = block else { return bodyFont() }
        let heading = Self.headings[level - 1]
        return font(size: fontSize * heading.scale, weight: heading.weight)
    }

    /// The body font, or a scaled copy of it for a marker that has to fit its room.
    func bodyFont(scale: CGFloat = 1) -> NSFont { font(size: fontSize * scale, weight: .regular) }

    private func font(size: CGFloat, weight: NSFont.Weight) -> NSFont {
        let font = NSFont.systemFont(ofSize: size, weight: weight)
        guard let design = design.systemDesign,
              let descriptor = font.fontDescriptor.withDesign(design) else { return font }
        return NSFont(descriptor: descriptor, size: size) ?? font
    }
}
