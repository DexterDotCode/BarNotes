//
//  ContentView.swift
//  TopNotes
//
//  Created by Tanish Mittal on 26/03/25.
//

import OSLog
import ServiceManagement
import SwiftUI


struct ContentView: View {
	@Environment(AppState.self) var appState
	@Environment(\.appearsActive) var appearsActive
	
	@AppStorage("fontSize") var fontSize = 13.0
	@AppStorage("fontDesign") var fontDesign: FontDesign = .system
	@AppStorage("bgColor") var theme: ThemeColors = .blue
	
	@Bindable var model: NotesModel
	@State private var editor = EditorController()
	@State private var showPopover = false
	@State private var showTipJar = false
	
	var body: some View {
		VStack(spacing: 8) {
			if model.isSearching {
				SearchPane(model: model)
			} else {
				FormatBar(controller: editor)
				MarkdownEditor(text: Binding(get: { model.currentBody }, set: { model.setBody($0) }),
							   fontSize: fontSize, fontDesign: fontDesign,
							   textColor: theme.fontColor,
							   controller: editor,
							   onFontSizeStep: { fontSize = min(max(fontSize + Double($0), 9), 32) },
							   focusRequest: model.focusRequest)
			}
			
			footer
		}
		.padding()
		.tint(theme.fontColor)
		.background(theme.bgColor)
		.background(shortcuts)
		.onChange(of: appState.launchAtLogin) { _, state in
			launchAtLoginByToggle(state)
		}
		.onChange(of: appearsActive) { _, state in
			launchAtLoginFromSettings(state)
		}
		.onAppear(perform: checkLaunchAtLoginStatus)
	}
	
	private var footer: some View {
		HStack {
			Menu {
				Button("Copy") { copy(model.currentBody) }
				Button("Copy as Plain Text") { copy(MarkdownEditing.plainText(model.currentBody)) }
			} label: {
				Image(systemName: "doc.on.doc")
			}
			.menuStyle(.borderlessButton)
			.menuIndicator(.hidden)
			.fixedSize()
			.accessibilityLabel("Copy note")
			.help("Copy")
			
			Button {
				showTipJar.toggle()
			} label: {
				Image(systemName: "heart.fill")
			}
			.buttonStyle(.accessoryBar)
			.accessibilityLabel("Tip Jar")
			.help("Tip Jar")
			
			Button {
				showPopover.toggle()
			} label: {
				Image(systemName: "ellipsis")
			}
			.buttonStyle(.accessoryBar)
			.accessibilityLabel("Settings")
			.help("Settings")
			
			Spacer()
			
			Text("\(model.wordCount) words")
				.foregroundStyle(.secondary)
			Text(model.positionLabel)
				.foregroundStyle(.secondary)
				.monospacedDigit()
			
			Button {
				model.isPinned.toggle()
			} label: {
				Image(systemName: model.isPinned ? "pin.fill" : "pin")
			}
			.buttonStyle(.accessoryBar)
			.accessibilityLabel(model.isPinned ? "Unpin window" : "Pin window")
			.help(model.isPinned ? "Unpin (⌘P)" : "Pin (⌘P)")
		}
		.font(.caption)
		.popover(isPresented: $showPopover,
				 attachmentAnchor: .point(.trailing),
				 arrowEdge: .bottom) {
			Settings(fontSize: $fontSize, theme: $theme, fontDesign: $fontDesign)
		}
		.popover(isPresented: $showTipJar,
				 attachmentAnchor: .point(.top),
				 arrowEdge: .bottom) {
			TipJarView()
		}
	}
	
	/// Invisible buttons that carry the app's keyboard shortcuts.
	private var shortcuts: some View {
		Group {
			Button("New Note") { model.newNote() }.keyboardShortcut("n")
			Button("Previous Note") { model.previousNote() }.keyboardShortcut("[")
			Button("Next Note") { model.nextNote() }.keyboardShortcut("]")
			Button("Search") { model.startSearch() }.keyboardShortcut("f")
			Button("Delete Note") { model.deleteCurrent() }.keyboardShortcut("d")
			Button("Pin") { model.isPinned.toggle() }.keyboardShortcut("p")
		}
		.opacity(0)
		.allowsHitTesting(false)
	}
	
	private func copy(_ text: String) {
		NSPasteboard.general.clearContents()
		NSPasteboard.general.setString(text, forType: .string)
		Logger.dataOperations.info("Text copied")
	}
	
	private func launchAtLoginByToggle(_ state: Bool) {
		if state == true {
			try? SMAppService.mainApp.register()
			Logger.dataOperations.info("Launch at login in set to true")
		} else {
			try? SMAppService.mainApp.unregister()
			Logger.dataOperations.info("Launch at login in set to false")
		}
	}
	
	/// If user remove the app from Login Items in Settings directly,
	/// and the app window is also opened, which is not possible in this app
	/// but just to be safe and ensure reliability,
	/// the `onChanged` method updates the UI state
	/// when the app window regains focus by using the `appearsActive` environment value.
	private func launchAtLoginFromSettings(_ state: Bool) {
		guard state else { return }
		if SMAppService.mainApp.status == .enabled {
			appState.launchAtLogin = true
			Logger.dataOperations.info("Launch at login in set to true from the settings")
		} else {
			appState.launchAtLogin = false
			Logger.dataOperations.info("Launch at login in set to false from the settings")
		}
	}
	
	/// Checking the current login status at launch
	private func checkLaunchAtLoginStatus() {
		if SMAppService.mainApp.status == .enabled {
			appState.launchAtLogin = true
			Logger.dataOperations.info("Launch at login appears to be true")
		} else {
			appState.launchAtLogin = false
			Logger.dataOperations.info("Launch at login appears to be false")
		}
	}
}
