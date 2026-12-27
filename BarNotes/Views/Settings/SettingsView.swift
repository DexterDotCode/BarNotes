//
//  SettingsView.swift
//  BarNotes
//
//  Created by Tanish Mittal on 03/04/25.
//

import SwiftUI

/// The Settings window's content: a sidebar and the selected tab. The window has no
/// visible title bar, so the sidebar runs up behind the close button.
struct SettingsView: View {
	static let size = CGSize(width: 880, height: 640)
	/// Height of the title bar area, which holds the close button and the heading.
	private static let titleBarHeight: CGFloat = 52
	
	@Environment(Preferences.self) private var preferences
	
	private var selection: SettingsTab {
		SettingsTab.available.contains(preferences.settingsTab) ? preferences.settingsTab : .tips
	}
	
	var body: some View {
		HStack(spacing: 0) {
			sidebar
			VStack(alignment: .leading, spacing: 0) {
				Text(selection.heading)
					.font(.system(size: 15, weight: .bold))
					.accessibilityAddTraits(.isHeader)
					.frame(height: Self.titleBarHeight)
				SettingsTabContent(tab: selection)
					.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
			}
			.padding(.horizontal, 20)
			.padding(.bottom, 20)
		}
		.font(.system(size: 13))
		.frame(width: Self.size.width, height: Self.size.height)
		.background(Color(nsColor: .textBackgroundColor))
	}
	
	private var sidebar: some View {
		VStack(alignment: .leading, spacing: 2) {
			ForEach(SettingsTab.available) { tab in
				SidebarRow(tab: tab, isSelected: tab == selection) { preferences.settingsTab = tab }
			}
			Spacer()
			Text("BarNotes \(AppVersion.current)")
				.font(.system(size: 11))
				.monospacedDigit()
				.foregroundStyle(Color.mutedText)
				.padding(.horizontal, 8)
		}
		.padding(.horizontal, 8)
		.padding(.top, Self.titleBarHeight - 8)
		.padding(.bottom, 12)
		.frame(width: 200)
		.background {
			RoundedRectangle(cornerRadius: 12, style: .continuous)
				.fill(Color(nsColor: .windowBackgroundColor))
				.shadow(color: .black.opacity(0.06), radius: 4, y: 2)
				.overlay {
					RoundedRectangle(cornerRadius: 12, style: .continuous)
						.strokeBorder(Color.primary.opacity(0.09), lineWidth: 0.5)
				}
		}
		.padding([.leading, .vertical], 8)
	}
}
