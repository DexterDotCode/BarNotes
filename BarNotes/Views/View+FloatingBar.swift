import SwiftUI

extension View {
    /// A translucent capsule for controls that float over the note. The material turns
    /// opaque by itself when the user reduces transparency.
    func floatingBar() -> some View {
        padding(.horizontal, 3)
            .frame(height: 34)
            .background {
                Capsule()
                    .fill(.regularMaterial)
                    .shadow(color: .black.opacity(0.10), radius: 6, y: 3)
                    .overlay { Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5) }
            }
    }
}
