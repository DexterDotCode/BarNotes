import SwiftUI

/// The slim row of formatting buttons above the editor.
struct FormatBar: View {
    let controller: EditorController

    var body: some View {
        HStack(spacing: 4) {
            Menu {
                Button("Heading 1") { controller.setHeading(1) }
                Button("Heading 2") { controller.setHeading(2) }
                Button("Heading 3") { controller.setHeading(3) }
                Divider()
                Button("Body") { controller.setHeading(0) }
            } label: {
                Image(systemName: "textformat.size")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel("Heading")
            .help("Heading")

            button("bold", label: "Bold") { controller.toggleBold() }
            button("italic", label: "Italic") { controller.toggleItalic() }
            button("list.bullet", label: "Bulleted list") { controller.toggleList(.bullet) }
            button("list.number", label: "Numbered list") { controller.toggleList(.numbered) }
            button("checklist", label: "Task list") { controller.toggleList(.task) }
            Spacer()
        }
    }

    private func button(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol) }
            .buttonStyle(.accessoryBar)
            .accessibilityLabel(label)
            .help(label)
    }
}
