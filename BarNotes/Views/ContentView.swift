//
//  ContentView.swift
//  TopNotes
//
//  Created by Tanish Mittal on 26/03/25.
//

import OSLog
import SwiftUI


struct ContentView: View {
	@AppStorage("fontSize") var fontSize = 13.0
	@AppStorage("fontDesign") var fontDesign: FontDesign = .system
	@AppStorage("bgColor") var theme: ThemeColors = .blue
	
	@Bindable var model: NotesModel
	@State private var editor = EditorController()
	@AppStorage("settingsTab") private var settingsTab: SettingsTab = .basic
	@Environment(\.openSettings) private var openSettings
	@State private var toolbarsVisible = true
	@State private var idleTimer = IdleTimer(timeout: .seconds(2.5))
	
	/// The format bar and footer stay visible while searching.
	private var showToolbars: Bool { toolbarsVisible || model.isSearching }
	
	var body: some View {
		VStack(spacing: 8) {
			if model.isSearching {
				SearchPane(model: model)
			} else {
				FormatBar(controller: editor)
					.toolbarFade(visible: showToolbars)
				MarkdownEditor(text: Binding(get: { model.currentBody }, set: { model.setBody($0) }),
							   fontSize: fontSize, fontDesign: fontDesign,
							   textColor: theme.fontColor,
							   controller: editor,
							   onFontSizeStep: { fontSize = min(max(fontSize + Double($0), 9), 32) },
							   focusRequest: model.focusRequest)
			}
			
			footer
				.toolbarFade(visible: showToolbars)
		}
		.padding()
		.tint(theme.fontColor)
		.background(theme.bgColor)
		.onContinuousHover { phase in
			if case .active = phase { revealToolbars() }
		}
		.onAppear(perform: revealToolbars)
	}
	
	/// Shows both toolbars and hides them again after 2.5 idle seconds.
	/// Every mouse movement restarts the countdown without starting a new task.
	private func revealToolbars() {
		if !toolbarsVisible { toolbarsVisible = true }
		idleTimer.poke { toolbarsVisible = false }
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
				showSettings(.tipJar)
			} label: {
				Image(systemName: "heart.fill")
			}
			.buttonStyle(.accessoryBar)
			.accessibilityLabel("Tip Jar")
			.help("Tip Jar")
			
			Button {
				showSettings(.basic)
			} label: {
				Image(systemName: "ellipsis")
			}
			.buttonStyle(.accessoryBar)
			.accessibilityLabel("Settings")
			.help("Settings")
			
			Spacer()
			
			Text(NoteContent.wordCountLabel(model.wordCount))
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
			.help(model.isPinned ? "Unpin (\(Command.pin.displayString))" : "Pin (\(Command.pin.displayString))")
		}
		.font(.caption)
	}
	
	private func copy(_ text: String) {
		NSPasteboard.general.clearContents()
		NSPasteboard.general.setString(text, forType: .string)
		Logger.dataOperations.info("Text copied")
	}
	
	/// Opens the Settings window on the given tab and brings it in front of the panel.
	private func showSettings(_ tab: SettingsTab) {
		settingsTab = tab
		openSettings()
		NSApp.activate()
		// The panel floats above normal windows, so a pinned panel would hide Settings.
		DispatchQueue.main.async {
			guard let window = NSApp.windows.first(where: { $0.identifier?.rawValue.contains("Settings") == true }) else { return }
			window.level = .floating
			window.makeKeyAndOrderFront(nil)
		}
	}
}

/// Calls back once activity stops for `timeout`. Each poke only moves the
/// deadline; a single waiting task runs until the deadline holds.
@MainActor
private final class IdleTimer {
	private let timeout: Duration
	private var deadline = ContinuousClock.now
	private var waiting: Task<Void, Never>?
	
	init(timeout: Duration) {
		self.timeout = timeout
	}
	
	func poke(onIdle: @escaping @MainActor () -> Void) {
		deadline = .now + timeout
		guard waiting == nil else { return }
		waiting = Task {
			while ContinuousClock.now < deadline {
				try? await Task.sleep(until: deadline, clock: .continuous)
			}
			waiting = nil
			onIdle()
		}
	}
}

private extension View {
	/// Fades the view without changing layout. A hidden view ignores clicks.
	func toolbarFade(visible: Bool) -> some View {
		opacity(visible ? 1 : 0)
			.allowsHitTesting(visible)
			.animation(.easeInOut(duration: 0.25), value: visible)
	}
}
