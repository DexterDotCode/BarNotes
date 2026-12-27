import SwiftUI

/// A capsule button: white and quiet, or filled with the accent for a page's one main action.
struct CapsuleButtonStyle: ButtonStyle {
    var isProminent = false
    var fillsWidth = false

    func makeBody(configuration: Configuration) -> some View {
        CapsuleButton(configuration: configuration, isProminent: isProminent, fillsWidth: fillsWidth)
    }

    private struct CapsuleButton: View {
        let configuration: Configuration
        let isProminent: Bool
        let fillsWidth: Bool
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .lineLimit(1)
                .foregroundStyle(isProminent ? Color.white : .primary)
                .padding(.horizontal, 14)
                .frame(maxWidth: fillsWidth ? .infinity : nil)
                .frame(height: isProminent ? 32 : 28)
                .background {
                    Capsule()
                        .fill(isProminent ? Color.accentColor : Color(nsColor: .controlColor))
                        .shadow(color: .black.opacity(0.12), radius: 1, y: 1)
                        .overlay { Capsule().strokeBorder(Color.primary.opacity(isProminent ? 0 : 0.14), lineWidth: 0.5) }
                }
                .contentShape(.capsule)
                .opacity(configuration.isPressed ? 0.7 : isEnabled ? 1 : 0.42)
        }
    }
}
