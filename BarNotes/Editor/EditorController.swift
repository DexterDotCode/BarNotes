import Foundation

/// Lets SwiftUI buttons drive the text view that `MarkdownEditor` creates.
@MainActor
final class EditorController {
    weak var textView: MarkdownTextView?

    func toggleBold() { textView?.toggleBold() }
    func toggleItalic() { textView?.toggleItalic() }
    func setHeading(_ level: Int) { textView?.setHeading(level) }
    func toggleList(_ kind: MarkdownEditing.ListKind) { textView?.toggleList(kind) }
}
