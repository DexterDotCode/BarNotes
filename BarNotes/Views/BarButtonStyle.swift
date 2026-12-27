import SwiftUI

/// An icon button inside a floating bar.
struct BarButtonStyle: ButtonStyle {
    /// Keeps the pressed look, for example while the button's menu is open.
    var isActive = false

    func makeBody(configuration: Configuration) -> some View {
        BarButton(configuration: configuration, isActive: isActive)
    }

    private struct BarButton: View {
        let configuration: Configuration
        let isActive: Bool
        @State private var isHovered = false

        var body: some View {
            configuration.label
                .font(.system(size: 14))
                .frame(minWidth: 30, minHeight: 28)
                .background(Color.primary.opacity(fill), in: .capsule)
                .contentShape(.capsule)
                .onHover { isHovered = $0 }
        }

        private var fill: Double {
            if configuration.isPressed || isActive { return 0.12 }
            return isHovered ? 0.07 : 0
        }
    }
}
