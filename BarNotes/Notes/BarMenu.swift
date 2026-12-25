import AppKit
import BarNotesCore
import SwiftUI

/// Where a bar button opens its menu. Put a `MenuAnchorView` behind the button.
@MainActor
final class MenuAnchor {
    fileprivate weak var view: NSView?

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
/// item in its own font or hold the text size stepper. A menu never takes key status, so
/// the Panel does not see focus loss while one is open.
@MainActor
enum BarMenu {
    /// Heading 1 to 3 and Body, each in its own look, and the text size.
    static func textStyle(controller: EditorController, preferences: Preferences) -> NSMenu {
        let menu = NSMenu()
        let current = controller.currentBlock
        let styles: [(command: Command, size: CGFloat, weight: NSFont.Weight, isCurrent: Bool)] = [
            (.heading1, 20, .bold, current == .heading(1)),
            (.heading2, 16, .semibold, current == .heading(2)),
            (.heading3, 13, .semibold, current == .heading(3)),
            (.body, 13, .regular, current == .body),
        ]
        for style in styles {
            let item = ActionMenuItem(style.command.label) {
                // Choosing the style a line already has would toggle it off.
                if !style.isCurrent { controller.perform(style.command) }
            }
            item.attributedTitle = NSAttributedString(
                string: style.command.label,
                attributes: [.font: NSFont.systemFont(ofSize: style.size, weight: style.weight)])
            item.keyEquivalent = String(style.command.key)
            item.keyEquivalentModifierMask = style.command.modifiers
            item.state = style.isCurrent ? .on : .off
            menu.addItem(item)
        }
        menu.addItem(.separator())
        let size = NSMenuItem()
        let row = NSHostingView(rootView: TextSizeMenuRow().environment(preferences))
        row.frame.size = NSSize(width: 236, height: 32)
        row.autoresizingMask = .width
        size.view = row
        menu.addItem(size)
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

/// The last row of the text style menu.
private struct TextSizeMenuRow: View {
    @Environment(Preferences.self) private var preferences

    var body: some View {
        HStack(spacing: 8) {
            Text("Text size")
            Spacer()
            Text(preferences.fontSizeLabel)
                .monospacedDigit()
                .foregroundStyle(Color.mutedText)
            TextSizeStepper()
        }
        .font(.system(size: 13))
        .padding(.leading, 24)
        .padding(.trailing, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
