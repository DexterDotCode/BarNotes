//
//  Settings.swift
//  BarNotes
//
//  Created by Tanish Mittal on 03/04/25.
//

import KeyboardShortcuts
import OSLog
import SwiftUI

enum SettingsTab: String, CaseIterable, Identifiable {
	case tipJar, basic, shortcuts, credits
	
	var id: Self { self }
	
	var title: LocalizedStringKey {
		switch self {
		case .tipJar: "Tip Jar"
		case .basic: "Basic Settings"
		case .shortcuts: "Keyboard Shortcuts"
		case .credits: "Credits"
		}
	}
	
	var icon: String {
		switch self {
		case .tipJar: "heart.fill"
		case .basic: "gearshape"
		case .shortcuts: "keyboard"
		case .credits: "info.circle"
		}
	}
}

/// Content of the app's Settings window.
struct SettingsView: View {
	@AppStorage("settingsTab") private var selection: SettingsTab = .basic
	
	var body: some View {
		TabView(selection: $selection) {
			ForEach(SettingsTab.allCases) { tab in
				Group {
					switch tab {
					case .tipJar: TipJarView()
					case .basic: BasicSettingsView()
					case .shortcuts: KeyboardShortcutsView()
					case .credits: CreditsView()
					}
				}
				.tabItem { Label(tab.title, systemImage: tab.icon) }
				.tag(tab)
			}
		}
		.frame(width: 450, height: 480)
	}
}

struct BasicSettingsView: View {
	@Environment(AppState.self) var appState
	@Environment(\.appearsActive) private var appearsActive
	
	@AppStorage("fontSize") private var fontSize = 13.0
	@AppStorage("fontDesign") private var fontDesign: FontDesign = .system
	@AppStorage("bgColor") private var theme: ThemeColors = .blue
	@AppStorage("menubarIcon") private var menubarIcon: MenuBarIcon = .pencil
	
	var body: some View {
		@Bindable var appState = appState
		
		Form {
			LabeledContent("Font Size") {
				ControlGroup {
					Button("Decrease font size", systemImage: "minus") {
						withAnimation(.spring) { fontSize -= 1 }
					}
					
					Button("Increase font size", systemImage: "plus") {
						withAnimation(.spring) { fontSize += 1 }
					}
				}
				.fixedSize()
			}
			
			Picker("Note Font", selection: $fontDesign) {
				ForEach(FontDesign.allCases) { font in
					Text(font.description)
				}
			}
			
			Picker("Background Color", selection: $theme) {
				ForEach(ThemeColors.allCases) { bgColor in
					Text(bgColor.bgColorLabel)
				}
			}
			
			Picker("Menu Bar Icon", selection: $menubarIcon) {
				ForEach(MenuBarIcon.allCases) { menubarIcon in
					Image(systemName: menubarIcon.icon)
				}
			}
			
			Toggle("Launch at login", isOn: $appState.launchAtLogin)
			
			#if DIRECT_DISTRIBUTION
			Button("Check for Updates…") { AppUpdater.shared.checkForUpdates() }
			#endif
		}
		.formStyle(.grouped)
		.onChange(of: appState.launchAtLogin) {
			appState.applyLaunchAtLogin()
		}
		.onChange(of: appearsActive) { _, active in
			if active { appState.refreshLaunchAtLogin() }
		}
		.onAppear(perform: appState.refreshLaunchAtLogin)
	}
}

struct KeyboardShortcutsView: View {
	var body: some View {
		Form {
			Section {
				KeyboardShortcuts.Recorder("Open BarNotes", name: .toggleBarNotes)
			}
			
			Section("Shortcuts") {
				ForEach(ShortcutList.items, id: \.keys) { item in
					LabeledContent(item.action) {
						Text(item.keys)
							.foregroundStyle(.secondary)
					}
				}
			}
		}
		.formStyle(.grouped)
	}
}

struct CreditsView: View {
	@Environment(\.openURL) private var openURL
	
	var body: some View {
		VStack(spacing: 14) {
			Spacer()
			
			Text("BarNotes")
				.font(.title.bold())
			
			Text("Made with ❤️ by Tanish Mittal")
				.foregroundStyle(.secondary)
			
			HStack {
				Link("Github", destination: URL(string: "https://github.com/dexterdotcode/barnotes")!)
				
				Button("Leave a Review") {
					openURL(URL(string: "https://apps.apple.com/app/id6744329261?action=write-review")!)
				}
			}
			
			Spacer()
			
			Button("Quit BarNotes") {
				NSApp.terminate(nil)
			}
			.tint(.red)
		}
		.frame(maxWidth: .infinity)
		.padding()
	}
}

/// The keys the app responds to, for the read-only list in Settings. Panel commands
/// come from the Command table; editor rows stay hand-written until they move there.
enum ShortcutList {
	static let items: [(action: String, keys: String)] =
		Command.allCases.filter { $0.scope == .panel }.map { ($0.label, $0.displayString) }
		+ [
		("Leave search / close window", "Esc"),
		("Bold / italic", "⌘B  ⌘I"),
		("Heading 1–3 / body", "⌘⌥1 2 3 0"),
		("Bulleted list", "⌘⇧8"),
		("Numbered list", "⌘⇧7"),
		("Task list", "⌘⇧9"),
		("Indent / outdent", "Tab  ⇧Tab"),
		("Move line", "⌥↑  ⌥↓"),
		("Text size", "⌘+  ⌘-"),
		("Open link", "⌘Return"),
	]
}
