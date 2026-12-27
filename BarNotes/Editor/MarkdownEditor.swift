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
    /// Heading markers show only along with the bars.
    var showsHeadingMarkers = true
    /// Room kept above and below the note for the bars that float over it.
    var barHeight: CGFloat = 0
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
        // TextKit 1: the text view draws checkboxes through its layout manager.
        let textView = MarkdownTextView(usingTextLayoutManager: false)
        textView.delegate = context.coordinator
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
        context.coordinator.textView = textView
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
            scroll.contentView.scroll(to: NSPoint(x: 0, y: -barHeight))
            scroll.reflectScrolledClipView(scroll.contentView)
        } else if textView.string != text {
            // The same note with new text: an ordinary, undoable edit.
            let selection = textView.selectedRange()
            textView.apply(TextEdit(text: text, selection: NSRange(
                location: min(selection.location, (text as NSString).length), length: 0)))
            coordinator.restyle()
        } else if coordinator.lastStyle != style {
            coordinator.restyle()
        } else if coordinator.headingMarkersShown != showsHeadingMarkers {
            coordinator.updateHeadingMarkers()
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
        private(set) var headingMarkersShown = true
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
            let styler = self.styler
            let selection = textView.selectedRange()
            styler.apply(to: storage)
            textView.typingAttributes = styler.baseAttributes
            textView.setSelectedRange(selection)
            lastStyle = parent.style
            headingMarkersShown = parent.showsHeadingMarkers
        }

        func updateHeadingMarkers() {
            guard let storage = textView?.textStorage else { return }
            styler.updateHeadingMarkers(in: storage)
            headingMarkersShown = parent.showsHeadingMarkers
        }

        private var styler: MarkdownStyler {
            MarkdownStyler(typography: NoteTypography(fontSize: parent.fontSize, design: parent.fontDesign),
                           textColor: NSColor(parent.textColor), showsHeadingMarkers: parent.showsHeadingMarkers)
        }
    }
}
