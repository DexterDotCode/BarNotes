import AppKit
import SwiftUI

/// What the panel shows: the notes, or why they could not be opened.
struct PanelContent: View {
    let model: NotesModel?
    let errorMessage: String?
    let environment: AppEnvironment

    var body: some View {
        Group {
            if let model {
                ContentView(model: model)
            } else {
                Text(errorMessage ?? "Opening notes…")
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .appEnvironment(environment)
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
        blur.layer?.cornerRadius = 18
        blur.layer?.cornerCurve = .continuous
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
