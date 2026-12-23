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
	
	/// Every window is made by `AppDelegate`. SwiftUI requires one scene, so this one is
	/// empty, and its menu item and ⌘, are removed.
	var body: some Scene {
		SwiftUI.Settings {
			EmptyView()
		}
		.commands {
			CommandGroup(replacing: .appSettings) {}
		}
	}
}
