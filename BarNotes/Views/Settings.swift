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
	@Environment(Preferences.self) private var preferences
	
	var body: some View {
		@Bindable var preferences = preferences
		
		TabView(selection: $preferences.settingsTab) {
			ForEach(SettingsTab.allCases) { tab in
				Group {
					switch tab {
					case .tipJar: TipJarSettingsView()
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

/// Points to the Tip Jar window. Purchases don't run inside Settings: StoreKit's
/// payment sheet can't attach cleanly to a SwiftUI scene's window. See `TipJarWindow`.
struct TipJarSettingsView: View {
	@Environment(\.openTipJar) private var openTipJar
	
	var body: some View {
		VStack(spacing: 12) {
			Image(systemName: "heart.fill")
				.font(.largeTitle)
				.foregroundStyle(.pink)
			Text("Loving the app so far?")
				.font(.title2)
				.bold()
			Text("If BarNotes made you smile, you can send a little thank you. 🍫")
				.multilineTextAlignment(.center)
			Button("Open Tip Jar…") { openTipJar() }
				.controlSize(.large)
				.padding(.top, 8)
		}
		.fontDesign(.rounded)
		.padding()
		.frame(maxWidth: .infinity, maxHeight: .infinity)
	}
}


struct BasicSettingsView: View {
	@Environment(AppState.self) var appState
	@Environment(\.appearsActive) private var appearsActive
	
	@Environment(Preferences.self) private var preferences
	
	var body: some View {
		@Bindable var appState = appState
		@Bindable var preferences = preferences
		
		Form {
			LabeledContent("Font Size") {
				ControlGroup {
					Button("Decrease font size", systemImage: "minus") {
						preferences.stepFontSize(by: -1)
					}
					
					Button("Increase font size", systemImage: "plus") {
						preferences.stepFontSize(by: 1)
					}
				}
				.fixedSize()
			}
			
			Picker("Note Font", selection: $preferences.fontDesign) {
				ForEach(FontDesign.allCases) { font in
					Text(font.description)
				}
			}
			
			Picker("Background Color", selection: $preferences.theme) {
				ForEach(ThemeColors.allCases) { bgColor in
					Text(bgColor.bgColorLabel)
				}
			}
			
			Picker("Menu Bar Icon", selection: $preferences.menuBarIcon) {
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

/// The keys the app responds to, for the read-only list in Settings. Every row comes
/// from the Command table except Esc, which the Panel handles, and indent and outdent,
/// which are text view bindings.
enum ShortcutList {
	static let items: [(action: String, keys: String)] =
		Command.allCases.map { ($0.label, $0.displayString) }
		+ [("Leave search / close window", "Esc"), ("Indent / outdent", "Tab  ⇧Tab")]
}
