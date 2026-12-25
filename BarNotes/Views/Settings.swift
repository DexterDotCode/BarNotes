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

private struct SidebarRow: View {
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

enum AppVersion {
	static var current: String {
		Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
	}
}


struct BasicSettingsView: View {
	@Environment(AppState.self) var appState
	@Environment(\.appearsActive) private var appearsActive
	
	@Environment(Preferences.self) private var preferences
	
	var body: some View {
		VStack(alignment: .leading, spacing: 18) {
			SettingsGroup {
				textSizeRow
				SettingsDivider()
				fontRow
				SettingsDivider()
				colourRow
				SettingsDivider()
				iconRow
				SettingsDivider()
				loginRow
				#if DIRECT_DISTRIBUTION
				SettingsDivider()
				SettingsRow(title: "Updates") {
					Button("Check for updates…") { AppUpdater.shared.checkForUpdates() }
						.buttonStyle(CapsuleButtonStyle())
				}
				#endif
			}
			VStack(alignment: .leading, spacing: 6) {
				SettingsSectionTitle("Preview")
				NotePreview()
			}
		}
		.onChange(of: appState.launchAtLogin) {
			appState.applyLaunchAtLogin()
		}
		.onChange(of: appearsActive) { _, active in
			if active { appState.refreshLaunchAtLogin() }
		}
		.onAppear(perform: appState.refreshLaunchAtLogin)
	}
	
	private var textSizeRow: some View {
		let standard = Preferences.label(forFontSize: Preferences.defaultFontSize)
		let isChanged = preferences.fontSize != Preferences.defaultFontSize
		return SettingsRow(title: "Text size", detail: isChanged ? "Changed from \(standard)" : nil, minHeight: 48) {
			HStack(spacing: 10) {
				if isChanged {
					Button("Reset text size to \(standard)", systemImage: "arrow.counterclockwise") {
						preferences.fontSize = Preferences.defaultFontSize
					}
					.labelStyle(.iconOnly)
					.buttonStyle(.borderless)
					.foregroundStyle(Color.accentColor)
					.help("Reset to \(standard)")
				}
				Text(preferences.fontSizeLabel)
					.monospacedDigit()
				TextSizeStepper()
			}
		}
	}
	
	private var fontRow: some View {
		@Bindable var preferences = preferences
		return SettingsRow(title: "Note font") {
			Picker("Note font", selection: $preferences.fontDesign) {
				ForEach(FontDesign.allCases) { font in
					Text(font.description).tag(font)
				}
			}
			.labelsHidden()
			.fixedSize()
		}
	}
	
	private var colourRow: some View {
		SettingsRow(title: "Note colour") {
			HStack(spacing: 14) {
				Text(preferences.theme.label)
					.foregroundStyle(Color.mutedText)
					.accessibilityHidden(true)
				HStack(spacing: 9) {
					ForEach(ThemeColors.allCases) { theme in
						ColourSwatch(theme: theme, isSelected: theme == preferences.theme) {
							preferences.theme = theme
						}
					}
				}
			}
			.accessibilityElement(children: .contain)
			.accessibilityLabel("Note colour")
		}
	}
	
	private var iconRow: some View {
		@Bindable var preferences = preferences
		return SettingsRow(title: "Menu bar icon", minHeight: 44) {
			Picker("Menu bar icon", selection: $preferences.menuBarIcon) {
				ForEach(MenuBarIcon.choices(current: preferences.menuBarIcon)) { icon in
					Image(systemName: icon.icon)
						.accessibilityLabel(icon.label)
						.tag(icon)
				}
			}
			.pickerStyle(.segmented)
			.labelsHidden()
			.fixedSize()
		}
	}
	
	private var loginRow: some View {
		@Bindable var appState = appState
		return SettingsRow(title: "Launch at login") {
			Toggle("Launch at login", isOn: $appState.launchAtLogin)
				.toggleStyle(.switch)
				.labelsHidden()
		}
	}
}

/// A round colour button. Translucent, which has no colour, shows a split circle.
private struct ColourSwatch: View {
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

/// A sample note in the chosen colour, font and size.
private struct NotePreview: View {
	@Environment(Preferences.self) private var preferences
	
	var body: some View {
		VStack(alignment: .leading, spacing: 2) {
			Text("Thursday planning")
				.font(.system(size: preferences.fontSize * 22 / 15, weight: .bold, design: preferences.fontDesign.fontDesign))
			Text("Ship 2.0 before the holidays. Keep the panel tiny.")
				.font(.system(size: preferences.fontSize, design: preferences.fontDesign.fontDesign))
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

/// The keys the app responds to, for the read-only lists in Settings. Every row comes
/// from the Command table except Esc, which the Panel handles, and indent and outdent,
/// which are text view bindings.
enum ShortcutList {
	typealias Item = (action: String, keys: String)
	
	struct Section {
		let title: String
		let items: [Item]
	}
	
	private static let editingCommands: [Command] = [.openLink, .moveLineUp, .moveLineDown]
	
	static let notes = Section(title: "Notes and window", items: rows { $0.scope == .panel })
	static let editing = Section(
		title: "Editing",
		items: rows { editingCommands.contains($0) }
			+ [("Leave search / close window", "esc"), ("Indent / outdent", "tab  ⇧tab")])
	/// Every other editor command, so a new command always shows up somewhere.
	static let formatting = Section(
		title: "Formatting", items: rows { $0.scope == .editor && !editingCommands.contains($0) })
	
	static let items: [Item] = notes.items + editing.items + formatting.items
	
	private static func rows(where isIncluded: (Command) -> Bool) -> [Item] {
		Command.allCases.filter(isIncluded).map { ($0.label, $0.displayString) }
	}
}
