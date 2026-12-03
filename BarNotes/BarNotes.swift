//
//  TopNotesApp.swift
//  TopNotes
//
//  Created by Tanish Mittal on 26/03/25.
//

import SwiftUI


@main
struct BarNotes: App {
	@NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
	
	/// The menu bar icon and window live in `AppDelegate`. A SwiftUI app still needs one scene.
	var body: some Scene {
		SwiftUI.Settings { EmptyView() }
	}
}
