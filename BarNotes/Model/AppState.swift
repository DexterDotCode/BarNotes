//
//  AppState.swift
//  BarNotes
//
//  Created by Tanish Mittal on 03/04/25.
//

import BarNotesCore
import Foundation
import OSLog
import ServiceManagement

/// Tracks the launch at login setting and keeps it in step with the system.
@MainActor
@Observable
final class AppState {
	
	/// What the toggle shows. By default the app shouldn't launch at login without the user's permission ~ Apple.
	var launchAtLogin = false
	
	private var isLoginItemEnabled: Bool { SMAppService.mainApp.status == .enabled }
	
	/// The user can remove the app from Login Items in System Settings directly,
	/// so call this when the Settings window appears or regains focus.
	func refreshLaunchAtLogin() {
		launchAtLogin = isLoginItemEnabled
	}
	
	/// Registers or unregisters the login item to match the toggle. If the system refuses,
	/// the toggle goes back to the real status instead of showing a state that isn't true.
	func applyLaunchAtLogin() {
		if launchAtLogin != isLoginItemEnabled {
			do {
				if launchAtLogin {
					try SMAppService.mainApp.register()
				} else {
					try SMAppService.mainApp.unregister()
				}
				Logger.dataOperations.info("Launch at login set to \(self.launchAtLogin)")
			} catch {
				Logger.dataOperations.error("Launch at login change failed: \(error.localizedDescription, privacy: .public)")
			}
		}
		refreshLaunchAtLogin()
	}
}
