import SwiftUI

extension Color {
    /// Supporting text on a window background. Darker than `.secondary`, which falls
    /// below 4.5:1 on white.
    static let mutedText = Color.primary.opacity(0.68)
    /// Supporting text on note paper.
    static let mutedInk = Color.primary.opacity(0.77)
}
