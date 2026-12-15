import SwiftUI

/// The slim row of formatting buttons above the editor. Each button performs the same
/// Command as its keyboard shortcut.
struct FormatBar: View {
    let controller: EditorController

    private static let headings: [Command] = [.heading1, .heading2, .heading3, .body]

    var body: some View {
        HStack(spacing: 4) {
            Menu {
                ForEach(Self.headings, id: \.self) { command in
                    if command == .body { Divider() }
                    Button(command.label) { controller.perform(command) }
                }
            } label: {
                Image(systemName: "textformat.size")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("Heading")
            .help("Heading (\(Self.headings.map(\.displayString).joined(separator: " ")))")

            button("bold", .bold)
            button("italic", .italic)
            button("list.bullet", .bulletedList)
            button("list.number", .numberedList)
            button("checklist", .taskList)
            Spacer()
        }
    }

    private func button(_ symbol: String, _ command: Command) -> some View {
        Button { controller.perform(command) } label: { Image(systemName: symbol) }
            .buttonStyle(.accessoryBar)
            .accessibilityLabel(command.label)
            .help("\(command.label) (\(command.displayString))")
    }
}
