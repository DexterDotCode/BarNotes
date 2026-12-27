import SwiftUI

/// A white glyph on a rounded, coloured square.
struct IconTile: View {
    let image: Image
    let color: Color
    var glyph: Color = .white
    var size: CGFloat = 28

    var body: some View {
        image
            .resizable()
            .scaledToFit()
            .frame(width: size * 0.56, height: size * 0.56)
            .foregroundStyle(glyph)
            .frame(width: size, height: size)
            .background(color, in: .rect(cornerRadius: size * 0.25, style: .continuous))
            .accessibilityHidden(true)
    }
}
