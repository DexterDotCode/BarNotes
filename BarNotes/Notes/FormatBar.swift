import SwiftUI

/// The capsule of formatting buttons that floats above the note. Each button performs the
/// same Command as its keyboard shortcut. The text style menu sets a style instead of
/// toggling it.
struct FormatBar: View {
    let controller: EditorController
    /// Told when the text style menu is open, which keeps the Bars visible.
    let bars: BarsVisibility

    /// Finds the Bar under the pointer once the menu closes.
    let barUnderPointer: () -> BarsVisibility.Bar?

    @State private var anchor = MenuAnchor()

    private static let headings: [Command] = [.heading1, .heading2, .heading3, .body]

    var body: some View {
        HStack(spacing: 1) {
            styleButton
            divider
            button("bold", .bold)
            button("italic", .italic)
            divider
            button("list.bullet", .bulletedList)
            button("list.number", .numberedList)
            button("checklist", .taskList)
        }
        .floatingBar()
    }

    private var styleButton: some View {
        Button {
            bars.menuOpened(on: .formatBar)
            anchor.openBelow(BarMenu.textStyle(controller: controller))
            bars.menuClosed(pointerOver: barUnderPointer())
        } label: {
            HStack(spacing: 4) {
                Text("Aa").fontWeight(.medium)
                Image(systemName: "chevron.down").font(.system(size: 8, weight: .semibold))
            }
            .padding(.horizontal, 8)
        }
        .buttonStyle(BarButtonStyle(isActive: bars.openMenu == .formatBar))
        .background { MenuAnchorView(anchor: anchor) }
        .accessibilityLabel("Text style")
        .help("Text style (\(Self.headings.map(\.displayString).joined(separator: " ")))")
    }

    private var divider: some View {
        Rectangle().fill(Color.primary.opacity(0.14)).frame(width: 1, height: 16).padding(.horizontal, 3)
    }

    private func button(_ symbol: String, _ command: Command) -> some View {
        Button { controller.perform(command) } label: { Image(systemName: symbol) }
            .buttonStyle(BarButtonStyle())
            .accessibilityLabel(command.label)
            .help("\(command.label) (\(command.displayString))")
    }
}
