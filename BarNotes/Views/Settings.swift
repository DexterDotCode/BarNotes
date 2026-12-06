//
//  Settings.swift
//  BarNotes
//
//  Created by Tanish Mittal on 03/04/25.
//

import KeyboardShortcuts
import OSLog
import ServiceManagement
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
		}
		.formStyle(.grouped)
		.onChange(of: appState.launchAtLogin) { _, state in
			launchAtLoginByToggle(state)
		}
		.onChange(of: appearsActive) { _, active in
			if active { syncLaunchAtLoginStatus() }
		}
		.onAppear(perform: syncLaunchAtLoginStatus)
	}
	
	private func launchAtLoginByToggle(_ state: Bool) {
		if state {
			try? SMAppService.mainApp.register()
			Logger.dataOperations.info("Launch at login in set to true")
		} else {
			try? SMAppService.mainApp.unregister()
			Logger.dataOperations.info("Launch at login in set to false")
		}
	}
	
	/// The user can remove the app from Login Items in System Settings directly,
	/// so the toggle is re-synced with the real status whenever the window appears or regains focus.
	private func syncLaunchAtLoginStatus() {
		appState.launchAtLogin = SMAppService.mainApp.status == .enabled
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

/// The keys the app responds to, for the read-only list in Settings.
enum ShortcutList {
	static let items: [(action: String, keys: String)] = [
		("New note", "⌘N"),
		("Previous / next note", "⌘[  ⌘]"),
		("Search notes", "⌘F"),
		("Delete note", "⌘D"),
		("Pin window", "⌘P"),
		("Close window", "⌘W  Esc"),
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
