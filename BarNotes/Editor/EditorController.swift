import Foundation

/// Lets SwiftUI buttons drive the text view that `MarkdownEditor` creates.
@MainActor
final class EditorController {
    weak var textView: MarkdownTextView?

    /// Performs an editor command exactly as its keyboard shortcut does.
    func perform(_ command: Command) { textView?.perform(command) }
}
