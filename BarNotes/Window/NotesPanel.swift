import AppKit

/// The borderless, resizable window that holds the notes. A borderless window refuses
/// key status unless told otherwise, and without it the text view cannot take input.
final class NotesPanel: NSPanel {
    /// Gets key events before the views do. Return `true` to consume the event.
    var onKeyEvent: ((NSEvent) -> Bool)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    init() {
        super.init(contentRect: NSRect(origin: .zero, size: Preferences.defaultPanelSize),
                   styleMask: [.borderless, .resizable],
                   backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        contentMinSize = Preferences.minimumPanelSize
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if onKeyEvent?(event) == true { return true }
        return super.performKeyEquivalent(with: event)
    }
}

/// Where the Panel opens: under the menu bar icon and fully inside the screen's visible frame.
enum PanelPlacement {
    /// The gap kept between the Panel and the icon and the visible frame's edges.
    static let margin: CGFloat = 4

    /// Centres `size` under `icon`, keeping `margin` from the icon and from the edges of
    /// `visibleFrame`. A size that cannot fit shrinks to the room there is.
    static func frame(icon: CGRect, visibleFrame: CGRect, size: CGSize) -> CGRect {
        let top = min(icon.minY, visibleFrame.maxY) - margin
        let width = min(size.width, visibleFrame.width - 2 * margin)
        let height = min(size.height, top - visibleFrame.minY - margin)
        let x = min(max(icon.midX - width / 2, visibleFrame.minX + margin),
                    visibleFrame.maxX - width - margin)
        return CGRect(x: x, y: top - height, width: width, height: height)
    }
}
