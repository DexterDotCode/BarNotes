import AppKit
import SwiftUI

/// What the panel shows: the notes, or why they could not be opened.
struct PanelContent: View {
    let model: NotesModel?
    let errorMessage: String?
    let session: PanelSession
    let appState: AppState
    let tipsStore: TipsStore
    let preferences: Preferences
    let openTipJar: @MainActor () -> Void

    var body: some View {
        Group {
            if let model {
                ContentView(model: model)
                    .environment(session)
                    .environment(appState)
                    .environment(tipsStore)
                    .environment(preferences)
                    .environment(\.openTipJar, OpenTipJarAction(open: openTipJar))
            } else {
                Text(errorMessage ?? "Opening notes…")
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

extension NSView {
    /// A rounded blur view that hosts SwiftUI content and fills its parent.
    static func panelBackground(hosting content: NSView) -> NSView {
        let blur = NSVisualEffectView()
        blur.material = .popover
        blur.state = .active
        blur.blendingMode = .behindWindow
        blur.wantsLayer = true
        blur.layer?.cornerRadius = 10
        blur.layer?.masksToBounds = true

        content.translatesAutoresizingMaskIntoConstraints = false
        blur.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: blur.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: blur.trailingAnchor),
            content.topAnchor.constraint(equalTo: blur.topAnchor),
            content.bottomAnchor.constraint(equalTo: blur.bottomAnchor),
        ])
        return blur
    }
}
