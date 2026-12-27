import AppKit
import BarNotesCore
import Testing
@testable import BarNotes

@Suite struct NoteTypographyTests {
    private func weight(_ font: NSFont) -> CGFloat? {
        let traits = font.fontDescriptor.object(forKey: .traits) as? [NSFontDescriptor.TraitKey: Any]
        return traits?[.weight] as? CGFloat
    }

    @Test(arguments: FontDesign.allCases)
    func theScaleIsTheSameInEveryDesign(design: FontDesign) throws {
        let typography = NoteTypography(fontSize: 15, design: design)
        let scale: [(MarkdownBlock, CGFloat, NSFont.Weight)] = [
            (.heading(1), 22, .bold), (.heading(2), 18, .semibold), (.heading(3), 13, .semibold),
            (.body, 15, .regular), (.bullet, 15, .regular), (.numbered(1), 15, .regular), (.task(checked: true), 15, .regular),
        ]
        for (block, size, expected) in scale {
            let font = typography.font(for: block)
            #expect(abs(font.pointSize - size) < 0.001, "\(block)")
            #expect(abs(try #require(weight(font)) - expected.rawValue) < 0.01, "\(block)")
        }
    }

    @Test func fontsGrowWithTheTextSize() {
        let typography = NoteTypography(fontSize: 30, design: .serif)
        #expect(typography.font(for: .body).pointSize == 30)
        #expect(abs(typography.font(for: .heading(1)).pointSize - 44) < 0.001)
        #expect(typography.bodyFont(scale: 0.5).pointSize == 15)
    }
}
