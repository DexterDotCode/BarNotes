import KeyboardShortcuts
import SwiftUI

struct KeyboardShortcutsView: View {
	var body: some View {
		VStack(spacing: 18) {
			recorder
			HStack(alignment: .top, spacing: 16) {
				VStack(spacing: 18) {
					list(ShortcutList.notes)
					list(ShortcutList.editing)
				}
				list(ShortcutList.formatting)
			}
		}
	}
	
	private var recorder: some View {
		SettingsGroup {
			HStack(spacing: 12) {
				VStack(alignment: .leading, spacing: 1) {
					Text("Open BarNotes").fontWeight(.semibold)
					Text("Works from any app. Click the keys to record new ones.")
						.font(.system(size: 12))
						.foregroundStyle(Color.mutedText)
				}
				Spacer(minLength: 0)
				KeyboardShortcuts.Recorder(for: .toggleBarNotes)
			}
			.padding(.horizontal, 12)
			.frame(minHeight: 56)
		}
	}
	
	private func list(_ section: ShortcutList.Section) -> some View {
		VStack(alignment: .leading, spacing: 6) {
			SettingsSectionTitle(section.title)
			SettingsGroup {
				ForEach(section.items.indices, id: \.self) { index in
					if index > 0 { SettingsDivider() }
					HStack(spacing: 12) {
						Text(section.items[index].action)
						Spacer(minLength: 0)
						Text(section.items[index].keys)
							.foregroundStyle(Color.mutedText)
							.kerning(0.8)
					}
					.lineLimit(1)
					.padding(.horizontal, 12)
					.frame(height: 27)
					.accessibilityElement(children: .combine)
				}
			}
		}
	}
}
