//
//  TopNotesApp.swift
//  TopNotes
//
//  Created by Tanish Mittal on 26/03/25.
//

import SwiftUI


@main
struct BarNotes: App {
	@AppStorage("menubarIcon") private var menubarIcon: MenuBarIcon = .pencil
	@State private var model: NotesModel?
	@State private var startupError: String?
	
    var body: some Scene {
		MenuBarExtra("BarNotes", systemImage: menubarIcon.icon) {
            Group {
				if let model {
					ContentView(model: model)
						.environment(AppState())
						.environment(TipsStore())
				} else {
					Text(startupError ?? "Opening notes…")
						.padding()
				}
			}
			.frame(width: 400, height: 350)
			.task {
				guard model == nil else { return }
				do { model = try NotesModel.live() } catch { startupError = "Couldn't open your notes: \(error.localizedDescription)" }
			}
        }
		.menuBarExtraStyle(.window)
    }
}



