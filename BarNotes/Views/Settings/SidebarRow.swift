import SwiftUI

struct SidebarRow: View {
	let tab: SettingsTab
	let isSelected: Bool
	let select: () -> Void
	@State private var isHovered = false
	
	var body: some View {
		Button(action: select) {
			HStack(spacing: 8) {
				IconTile(image: Image(systemName: tab.icon), color: tab.color, size: 20)
				Text(tab.title)
				Spacer(minLength: 0)
			}
			.foregroundStyle(isSelected ? Color.white : .primary)
			.padding(.leading, 5)
			.frame(height: 28)
			.background(isSelected ? Color.accentColor : Color.primary.opacity(isHovered ? 0.05 : 0),
						in: .rect(cornerRadius: 8, style: .continuous))
			.contentShape(.rect)
		}
		.buttonStyle(.plain)
		.onHover { isHovered = $0 }
		.accessibilityAddTraits(isSelected ? .isSelected : [])
	}
}
