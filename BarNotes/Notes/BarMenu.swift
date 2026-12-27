import AppKit
import BarNotesCore
import SwiftUI

/// Where a bar button opens its menu. Put a `MenuAnchorView` behind the button.
@MainActor
final class MenuAnchor {
    fileprivate weak var view: NSView?

    /// Where the pointer is now, from the top left of the window's content, as SwiftUI's
    /// global coordinates are.
    var pointerLocation: CGPoint? {
        guard let window = view?.window, let content = window.contentView else { return nil }
        let point = content.convert(window.mouseLocationOutsideOfEventStream, from: nil)
        return CGPoint(x: point.x, y: content.isFlipped ? point.y : content.bounds.height - point.y)
    }

    /// Opens `menu` just below the button, and returns once it closes.
    func openBelow(_ menu: NSMenu) {
        guard let view else { return }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: -6), in: view)
    }

    /// Opens `menu` just above the button, and returns once it closes.
    func openAbove(_ menu: NSMenu) {
        guard let view else { return }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: view.bounds.maxY + menu.size.height + 6), in: view)
    }
}

struct MenuAnchorView: NSViewRepresentable {
    let anchor: MenuAnchor

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        anchor.view = view
        return view
    }

    func updateNSView(_ view: NSView, context: Context) { anchor.view = view }
}

/// A menu item that runs a closure.
final class ActionMenuItem: NSMenuItem {
    private let run: () -> Void

    init(_ title: String, run: @escaping () -> Void) {
        self.run = run
        super.init(title: title, action: #selector(invoke), keyEquivalent: "")
        target = self
    }

    required init(coder: NSCoder) { fatalError("ActionMenuItem is only made in code") }

    @objc private func invoke() { run() }
}

/// The menus of the note's bars. They are AppKit menus because SwiftUI's cannot show an
/// item in its own font. A menu never takes key status, so
/// the Panel does not see focus loss while one is open.
@MainActor
enum BarMenu {
    /// Heading 1 to 3 and Body, each in its own look. A checkmark shows the style of the
    /// selected lines; a mixed selection has none.
    static func textStyle(controller: EditorController) -> NSMenu {
        let menu = NSMenu()
        let current = controller.blockStyle
        let styles: [(command: Command, size: CGFloat, weight: NSFont.Weight, style: MarkdownEditing.BlockStyle)] = [
            (.heading1, 20, .bold, .heading(1)),
            (.heading2, 16, .semibold, .heading(2)),
            (.heading3, 13, .semibold, .heading(3)),
            (.body, 13, .regular, .body),
        ]
        for style in styles {
            let item = ActionMenuItem(style.command.label) {
                // Set, not toggle: choosing the checked style must not turn it off.
                controller.setBlockStyle(style.style)
            }
            item.attributedTitle = NSAttributedString(
                string: style.command.label,
                attributes: [.font: NSFont.systemFont(ofSize: style.size, weight: style.weight)])
            item.keyEquivalent = String(style.command.key)
            item.keyEquivalentModifierMask = style.command.modifiers
            item.state = style.style == current ? .on : .off
            menu.addItem(item)
        }
        return menu
    }

    /// Copy with or without formatting, each saying what it keeps.
    static func copy(markdown: @escaping () -> Void, plainText: @escaping () -> Void) -> NSMenu {
        let menu = NSMenu()
        menu.addItem(item("Copy", detail: "Keeps headings, lists and tasks", symbol: "square.on.square", run: markdown))
        menu.addItem(item("Copy as plain text", detail: "Just the words, no formatting", symbol: "textformat", run: plainText))
        return menu
    }

    private static func item(_ title: String, detail: String, symbol: String, run: @escaping () -> Void) -> NSMenuItem {
        let item = ActionMenuItem(title, run: run)
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        if #available(macOS 14.4, *) { item.subtitle = detail } else { item.toolTip = detail }
        return item
    }
}
