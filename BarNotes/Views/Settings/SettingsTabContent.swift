import SwiftUI

/// What one tab of the Settings window shows.
struct SettingsTabContent: View {
	let tab: SettingsTab
	
	var body: some View {
		switch tab {
		case .basic: BasicSettingsView()
		case .shortcuts: KeyboardShortcutsView()
		case .tipJar: TipJarView()
		case .about: AboutView()
		}
	}
}
