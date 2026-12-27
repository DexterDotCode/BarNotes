import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
	case basic, shortcuts, tipJar
	/// Stored as "credits", its name in earlier versions.
	case about = "credits"
	
	/// The tabs in the sidebar. Downloads from GitHub can't use the App Store's tips.
	static var available: [SettingsTab] {
		#if DIRECT_DISTRIBUTION
		allCases.filter { $0 != .tipJar }
		#else
		allCases
		#endif
	}
	
	/// Where the user can tip: the Tip Jar, or Buy Me a Coffee in About.
	static var tips: SettingsTab { available.contains(.tipJar) ? .tipJar : .about }
	
	var id: Self { self }
	
	/// The name in the sidebar.
	var title: String {
		switch self {
		case .basic: String(localized: "Basic")
		case .shortcuts: String(localized: "Shortcuts")
		case .tipJar: String(localized: "Tip jar")
		case .about: String(localized: "About")
		}
	}
	
	/// The heading above the tab's content.
	var heading: String {
		switch self {
		case .basic: String(localized: "Basic settings")
		case .shortcuts: String(localized: "Keyboard shortcuts")
		case .tipJar, .about: title
		}
	}
	
	var icon: String {
		switch self {
		case .basic: "slider.horizontal.3"
		case .shortcuts: "keyboard"
		case .tipJar: "heart.fill"
		case .about: "info.circle"
		}
	}
	
	var color: Color {
		switch self {
		case .basic: Color(nsColor: .systemGray)
		case .shortcuts: Color(nsColor: .systemIndigo)
		case .tipJar: Color(nsColor: .systemPink)
		case .about: Color(nsColor: .systemBlue)
		}
	}
}
