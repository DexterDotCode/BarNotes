import SwiftUI

/// Rows in an inset, rounded container with a hairline between them.
struct SettingsGroup<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .frame(maxWidth: .infinity)
            .settingsCard()
    }
}

extension View {
    func settingsCard() -> some View {
        background(Color.primary.opacity(0.035), in: .rect(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.primary.opacity(0.06))
            }
    }
}
