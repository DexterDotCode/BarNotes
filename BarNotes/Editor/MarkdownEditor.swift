import BarNotesCore
import SwiftUI

/// SwiftUI wrapper around `MarkdownTextView`.
struct MarkdownEditor: NSViewRepresentable {
    @Binding var text: String
    /// The open note. A change means another note was loaded, which clears undo.
    var noteID: UUID?
    var fontSize: Double
    var fontDesign: FontDesign
    /// Heading markers show only along with the bars.
    var showsHeadingMarkers = true
    /// Room kept above and below the note for the bars that float over it.
    var barHeight: CGFloat = 0
    var controller: EditorController?
    var onFontSizeStep: (Int) -> Void = { _ in }
    /// Change this value to move keyboard focus into the editor.
    var focusRequest = 0

    /// What the editor shows. `Coordinator.show` works out what a new state changes.
    struct State {
        var noteID: UUID?
        var text: String
        var typography: NoteTypography
        var showsHeadingMarkers = true
        var focusRequest = 0
    }

    private var state: State {
        State(noteID: noteID, text: text, typography: NoteTypography(fontSize: fontSize, design: fontDesign),
              showsHeadingMarkers: showsHeadingMarkers, focusRequest: focusRequest)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSScrollView {
        let textView = context.coordinator.textView
        controller?.textView = textView

        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.automaticallyAdjustsContentInsets = false
        scroll.contentInsets = NSEdgeInsets(top: barHeight, left: 0, bottom: barHeight, right: 0)
        scroll.documentView = textView
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onTextChange = { text = $0 }
        coordinator.textView.onFontSizeStep = onFontSizeStep
        coordinator.show(state)
    }

    /// Owns the text view and brings it to each new state with the least work.
    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        let textView = Coordinator.makeTextView()
        /// Called with the whole text after each edit in the text view.
        var onTextChange: (String) -> Void = { _ in }
        /// The state last shown; `nil` until the first note is loaded.
        private var shown: State?
        /// The editor's own undo history. The window's would outlive this editor, and a
        /// text view has no window yet when its first note is loaded.
        private let undo = UndoManager()

        func undoManager(for view: NSTextView) -> UndoManager? { undo }

        override init() {
            super.init()
            textView.delegate = self
        }

        private static func makeTextView() -> MarkdownTextView {
            // TextKit 1: the text view draws checkboxes through its layout manager.
            let textView = MarkdownTextView(usingTextLayoutManager: false)
            textView.isRichText = false
            textView.allowsUndo = true
            textView.drawsBackground = false
            textView.isAutomaticQuoteSubstitutionEnabled = false
            textView.isAutomaticDashSubstitutionEnabled = false
            textView.isAutomaticTextReplacementEnabled = false
            textView.isVerticallyResizable = true
            textView.isHorizontallyResizable = false
            textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
            textView.autoresizingMask = .width
            textView.textContainer?.widthTracksTextView = true
            textView.textContainerInset = NSSize(width: 7, height: 2)
            return textView
        }

        /// Restyles only when the note changed, its text was replaced or the look changed.
        /// Typing restyles in `textDidChange`, and unrelated view updates
        /// (toolbar fade, hover) must not restyle long notes again.
        func show(_ state: State) {
            let previous = shown
            shown = state

            if previous == nil || previous?.noteID != state.noteID {
                load(state.text)
            } else if textView.string != state.text {
                // The same note with new text: an ordinary, undoable edit.
                let selection = textView.selectedRange()
                textView.apply(TextEdit(text: state.text, selection: NSRange(
                    location: min(selection.location, (state.text as NSString).length), length: 0)))
                restyle()
            } else if previous?.typography != state.typography {
                restyle()
            } else if previous?.showsHeadingMarkers != state.showsHeadingMarkers, let storage = textView.textStorage {
                styler?.updateHeadingMarkers(in: storage)
            }

            if (previous?.focusRequest ?? 0) != state.focusRequest {
                DispatchQueue.main.async { [textView] in textView.window?.makeFirstResponder(textView) }
            }
        }

        /// Replaces the note: undo starts empty and the text is scrolled to its top.
        private func load(_ text: String) {
            textView.string = text
            textView.breakUndoCoalescing()
            textView.undoManager?.removeAllActions()
            restyle()
            guard let scroll = textView.enclosingScrollView else { return }
            scroll.contentView.scroll(to: NSPoint(x: 0, y: -scroll.contentInsets.top))
            scroll.reflectScrolledClipView(scroll.contentView)
        }

        func textDidChange(_ notification: Notification) {
            onTextChange(textView.string)
            restyle()
        }

        private func restyle() {
            guard let styler, let storage = textView.textStorage else { return }
            let selection = textView.selectedRange()
            styler.apply(to: storage)
            textView.typingAttributes = styler.baseAttributes
            textView.setSelectedRange(selection)
        }

        private var styler: MarkdownStyler? {
            shown.map { MarkdownStyler(typography: $0.typography, showsHeadingMarkers: $0.showsHeadingMarkers) }
        }
    }
}
