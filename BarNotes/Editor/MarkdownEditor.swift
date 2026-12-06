import SwiftUI

/// SwiftUI wrapper around `MarkdownTextView`.
struct MarkdownEditor: NSViewRepresentable {
    @Binding var text: String
    var fontSize: Double
    var fontDesign: FontDesign
    var textColor: Color
    var controller: EditorController?
    var onFontSizeStep: (Int) -> Void = { _ in }
    /// Change this value to move keyboard focus into the editor.
    var focusRequest = 0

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

        if textView.string != text {
            textView.string = text
            textView.undoManager?.removeAllActions()
        }
        coordinator.restyle()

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
        }
    }
}

extension FontDesign {
    var systemDesign: NSFontDescriptor.SystemDesign? {
        switch self {
        case .system: nil
        case .monospace: .monospaced
        case .rounded: .rounded
        case .serif: .serif
        }
    }
}
