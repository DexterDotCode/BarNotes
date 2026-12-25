import BarNotesCore
import Foundation

/// Lets SwiftUI buttons drive the text view that `MarkdownEditor` creates.
@MainActor
final class EditorController {
    weak var textView: MarkdownTextView?

    /// The block style of the line holding the caret.
    var currentBlock: MarkdownBlock { textView?.currentBlock ?? .body }

    /// Performs an editor command exactly as its keyboard shortcut does.
    func perform(_ command: Command) { textView?.perform(command) }
}
