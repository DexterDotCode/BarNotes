import SwiftUI

extension Color {
    /// Supporting text on a window background. Darker than `.secondary`, which falls
    /// below 4.5:1 on white.
    static let mutedText = Color.primary.opacity(0.68)
    /// Supporting text on note paper.
    static let mutedInk = Color.primary.opacity(0.77)
}

// MARK: Bars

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

// MARK: Settings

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

/// One settings row: a title, an optional explanation and a trailing control.
struct SettingsRow<Control: View>: View {
    let title: String
    var detail: String?
    var minHeight: CGFloat = 40
    @ViewBuilder var control: Control

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                if let detail {
                    Text(detail).font(.system(size: 11)).foregroundStyle(Color.mutedText)
                }
            }
            Spacer(minLength: 0)
            control
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(minHeight: minHeight)
    }
}

struct SettingsDivider: View {
    var body: some View {
        Rectangle().fill(Color.primary.opacity(0.08)).frame(height: 1).padding(.horizontal, 12)
    }
}

struct SettingsSectionTitle: View {
    let title: String

    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .fontWeight(.semibold)
            .padding(.leading, 2)
            .accessibilityAddTraits(.isHeader)
    }
}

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
