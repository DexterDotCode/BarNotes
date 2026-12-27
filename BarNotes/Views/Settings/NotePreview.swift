import SwiftUI

/// A sample note in the chosen colour, font and size.
struct NotePreview: View {
	@Environment(Preferences.self) private var preferences
	
	private var typography: NoteTypography {
		NoteTypography(fontSize: preferences.fontSize, design: preferences.fontDesign)
	}
	
	var body: some View {
		VStack(alignment: .leading, spacing: 2) {
			Text("Thursday planning")
				.font(Font(typography.font(for: .heading(1))))
			Text("Ship 2.0 before the holidays. Keep the panel tiny.")
				.font(Font(typography.font(for: .body)))
		}
		.lineLimit(1)
		.frame(maxWidth: .infinity, alignment: .leading)
		.padding(.horizontal, 18)
		.padding(.vertical, 14)
		.background(preferences.theme.background, in: .rect(cornerRadius: 12, style: .continuous))
		.overlay {
			RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.5)
		}
		.accessibilityElement(children: .combine)
	}
}
