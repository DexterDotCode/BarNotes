//
//  BarNotes.swift
//  BarNotes
//
//  Created by Tanish Mittal on 26/03/25.
//

import SwiftUI


@main
struct BarNotes: App {
	@NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
	
	/// The menu bar icon and notes panel live in `AppDelegate`; the only SwiftUI scene is Settings.
	var body: some Scene {
		SwiftUI.Settings {
			SettingsView()
				.environment(appDelegate.appState)
				.environment(appDelegate.preferences)
				.environment(\.openTipJar, OpenTipJarAction { [appDelegate] in appDelegate.showTipJar() })
				.background(WindowReader { [appDelegate] in appDelegate.settingsWindow = $0 })
		}
	}
}
