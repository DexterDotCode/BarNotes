import BarNotesCore
import Foundation

/// Lets SwiftUI buttons drive the text view that `MarkdownEditor` creates.
@MainActor
final class EditorController {
    weak var textView: MarkdownTextView?

    /// The block style of the selected lines, or `nil` when they are mixed.
    var blockStyle: MarkdownEditing.BlockStyle? { textView?.blockStyle }

    /// Gives every selected line a block style.
    func setBlockStyle(_ style: MarkdownEditing.BlockStyle) { textView?.setBlockStyle(style) }

    /// Performs an editor command exactly as its keyboard shortcut does.
    func perform(_ command: Command) { textView?.perform(command) }
}
