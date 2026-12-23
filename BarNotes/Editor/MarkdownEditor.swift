import BarNotesCore
import SwiftUI

/// SwiftUI wrapper around `MarkdownTextView`.
struct MarkdownEditor: NSViewRepresentable {
    @Binding var text: String
    /// The open note. A change means another note was loaded, which clears undo.
    var noteID: UUID?
    var fontSize: Double
    var fontDesign: FontDesign
    var textColor: Color
    var controller: EditorController?
    var onFontSizeStep: (Int) -> Void = { _ in }
    /// Change this value to move keyboard focus into the editor.
    var focusRequest = 0

    /// The inputs that decide how the note is styled.
    struct Style: Equatable {
        var fontSize: Double
        var fontDesign: FontDesign
        var textColor: Color
    }

    var style: Style { Style(fontSize: fontSize, fontDesign: fontDesign, textColor: textColor) }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let textView = MarkdownTextView()
        textView.delegate = context.coordinator
        textView.isRichText = false
        textView.allowsUndo = true
        textView.drawsBackground = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isVerticallyResizable = true
        textView.autoresizingMask = .width
        textView.textContainer?.widthTracksTextView = true
        textView.textContainerInset = .zero
        context.coordinator.textView = textView
        controller?.textView = textView

        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.documentView = textView
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self
        guard let textView = coordinator.textView else { return }
        textView.onFontSizeStep = onFontSizeStep

        // Restyle only when the note changed, its text was replaced or the look changed.
        // Typing restyles in `textDidChange`, and unrelated view updates
        // (toolbar fade, hover) must not restyle long notes again.
        if coordinator.lastStyle == nil || coordinator.loadedNoteID != noteID {
            coordinator.loadedNoteID = noteID
            textView.string = text
            textView.breakUndoCoalescing()
            textView.undoManager?.removeAllActions()
            coordinator.restyle()
        } else if textView.string != text {
            // The same note with new text: an ordinary, undoable edit.
            let selection = textView.selectedRange()
            textView.apply(TextEdit(text: text, selection: NSRange(
                location: min(selection.location, (text as NSString).length), length: 0)))
            coordinator.restyle()
        } else if coordinator.lastStyle != style {
            coordinator.restyle()
        }

        if coordinator.lastFocusRequest != focusRequest {
            coordinator.lastFocusRequest = focusRequest
            DispatchQueue.main.async { textView.window?.makeFirstResponder(textView) }
        }
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: MarkdownEditor
        weak var textView: MarkdownTextView?
        var lastFocusRequest = 0
        var loadedNoteID: UUID?
        /// The style last applied to the text, so updates can skip restyling.
        private(set) var lastStyle: Style?
        /// The editor's own undo history. The window's would outlive this editor, and a
        /// text view has no window yet when its first note is loaded.
        private let undo = UndoManager()

        func undoManager(for view: NSTextView) -> UndoManager? { undo }

        init(_ parent: MarkdownEditor) { self.parent = parent }

        func textDidChange(_ notification: Notification) {
            guard let textView else { return }
            parent.text = textView.string
            restyle()
        }

        func restyle() {
            guard let textView, let storage = textView.textStorage else { return }
            let styler = MarkdownStyler(fontSize: parent.fontSize, design: parent.fontDesign.systemDesign,
                                        textColor: NSColor(parent.textColor))
            let selection = textView.selectedRange()
            styler.apply(to: storage)
            textView.typingAttributes = styler.baseAttributes
            textView.setSelectedRange(selection)
            lastStyle = parent.style
        }
    }
}
