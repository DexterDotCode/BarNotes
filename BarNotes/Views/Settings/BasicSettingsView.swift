import SwiftUI

struct BasicSettingsView: View {
	@Environment(AppState.self) private var appState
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
