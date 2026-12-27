import SwiftUI

/// Two joined buttons that step the note text size.
struct TextSizeStepper: View {
    @Environment(Preferences.self) private var preferences

    var body: some View {
        HStack(spacing: 2) {
            step("minus", by: -1, command: .textSizeDown)
                .disabled(preferences.fontSize <= Preferences.fontSizeRange.lowerBound)
            step("plus", by: 1, command: .textSizeUp)
                .disabled(preferences.fontSize >= Preferences.fontSizeRange.upperBound)
        }
        .padding(2)
        .background(Color.primary.opacity(0.07), in: .capsule)
    }

    private func step(_ symbol: String, by points: Int, command: Command) -> some View {
        Button { preferences.stepFontSize(by: points) } label: {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .medium))
                .frame(width: 30, height: 22)
                .contentShape(.capsule)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(command.label)
        .help("\(command.label) (\(command.displayString))")
    }
}

extension Preferences {
    /// "15 pt"
    var fontSizeLabel: String { Self.label(forFontSize: fontSize) }

    static func label(forFontSize size: Double) -> String { "\(size.formatted()) pt" }
}
