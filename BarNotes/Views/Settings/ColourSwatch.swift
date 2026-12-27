import SwiftUI

/// A round colour button. Translucent, which has no colour, shows a split circle.
struct ColourSwatch: View {
	let theme: ThemeColors
	let isSelected: Bool
	let select: () -> Void
	
	var body: some View {
		Button(action: select) {
			Circle()
				.fill(theme.background)
				.overlay {
					if theme == .translucent {
						Image(systemName: "circle.lefthalf.filled").resizable().foregroundStyle(Color.mutedText)
					}
				}
				.overlay { Circle().strokeBorder(Color.primary.opacity(0.2), lineWidth: 0.5) }
				.frame(width: 18, height: 18)
				.background {
					if isSelected {
						Circle().strokeBorder(Color.accentColor, lineWidth: 2).padding(-4)
					}
				}
				.contentShape(Circle().inset(by: -4))
		}
		.buttonStyle(.plain)
		.accessibilityLabel(theme.label)
		.accessibilityAddTraits(isSelected ? .isSelected : [])
		.help(theme.label)
	}
}
