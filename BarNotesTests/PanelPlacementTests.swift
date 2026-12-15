import CoreGraphics
import Testing
@testable import BarNotes

/// A 1440 by 900 screen whose menu bar takes the top 25 points.
private let visibleFrame = CGRect(x: 0, y: 0, width: 1440, height: 875)

private func icon(atX x: CGFloat) -> CGRect {
    CGRect(x: x, y: 875, width: 30, height: 25)
}

@Suite struct PanelPlacementTests {
    @Test(arguments: [
        ("centred", icon(atX: 700), CGSize(width: 600, height: 500), CGRect(x: 415, y: 371, width: 600, height: 500)),
        ("clamped left", icon(atX: 10), CGSize(width: 400, height: 350), CGRect(x: 4, y: 521, width: 400, height: 350)),
        ("clamped right", icon(atX: 1400), CGSize(width: 400, height: 350), CGRect(x: 1036, y: 521, width: 400, height: 350)),
        ("too tall", icon(atX: 700), CGSize(width: 400, height: 2000), CGRect(x: 515, y: 4, width: 400, height: 867)),
        ("too wide", icon(atX: 700), CGSize(width: 2000, height: 350), CGRect(x: 4, y: 521, width: 1432, height: 350)),
    ])
    func panelOpensFullyOnScreenUnderTheIcon(_ name: String, icon: CGRect, size: CGSize, expected: CGRect) {
        #expect(PanelPlacement.frame(icon: icon, visibleFrame: visibleFrame, size: size) == expected)
    }

    @MainActor
    @Test func defaultSizeOpensCentredUnderTheIcon() {
        let frame = PanelPlacement.frame(icon: icon(atX: 700), visibleFrame: visibleFrame, size: Preferences.defaultPanelSize)
        #expect(frame == CGRect(x: 515, y: 521, width: 400, height: 350))
    }

    @MainActor
    @Test func minimumSizeOpensCentredUnderTheIcon() {
        let frame = PanelPlacement.frame(icon: icon(atX: 700), visibleFrame: visibleFrame, size: Preferences.minimumPanelSize)
        #expect(frame == CGRect(x: 555, y: 631, width: 320, height: 240))
    }
}
