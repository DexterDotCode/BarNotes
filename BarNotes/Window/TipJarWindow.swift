import AppKit
import SwiftUI

/// The Tip Jar's own window, built in AppKit.
///
/// StoreKit adds its payment sheet (`NSRemoteView`) to the window's content view.
/// In a SwiftUI scene that view belongs to an `NSHostingController`, and AppKit warns
/// that adding subviews to it is unsupported. Here the content view is a plain
/// `NSView` that holds the SwiftUI content, so StoreKit has a view it may add to.
@MainActor
final class TipJarWindow: NSWindow {
    init(store: TipsStore) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 400, height: 420),
                   styleMask: [.titled, .closable],
                   backing: .buffered,
                   defer: false)
        title = "Tip Jar"
        isReleasedWhenClosed = false

        let hosting = NSHostingView(rootView: TipJarView().environment(store))
        hosting.translatesAutoresizingMaskIntoConstraints = false
        let container = NSView()
        container.addSubview(hosting)
        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: container.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
        contentView = container
        center()
    }
}

/// Opens the Tip Jar window. Call it like a function: `openTipJar()`.
///
/// Always equal to itself: the app sets it once at launch and never swaps it, so
/// views reading it need not update when the environment changes.
struct OpenTipJarAction: Equatable {
    let open: @MainActor () -> Void

    @MainActor func callAsFunction() { open() }

    static func == (lhs: Self, rhs: Self) -> Bool { true }
}

extension EnvironmentValues {
    /// Supplied by the app; does nothing by default.
    @Entry var openTipJar = OpenTipJarAction(open: {})
}
