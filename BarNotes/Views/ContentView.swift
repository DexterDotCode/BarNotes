//
//  ContentView.swift
//  BarNotes
//
//  Created by Tanish Mittal on 26/03/25.
//

import BarNotesCore
import OSLog
import SwiftUI


struct ContentView: View {
	@Environment(Preferences.self) private var preferences
	@Environment(PanelSession.self) private var session
	
	let model: NotesModel
	@State private var editor = EditorController()
	@Environment(\.openSettings) private var openSettings
	@Environment(\.openTipJar) private var openTipJar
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
							   fontSize: preferences.fontSize, fontDesign: preferences.fontDesign,
							   textColor: preferences.theme.fontColor,
							   controller: editor,
							   onFontSizeStep: preferences.stepFontSize(by:),
							   focusRequest: model.focusRequest)
			}
			
			footer
				.toolbarFade(visible: showToolbars)
		}
		.padding()
		.tint(preferences.theme.fontColor)
		.background(preferences.theme.bgColor)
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
				openTipJar()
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
				session.isPinned.toggle()
			} label: {
				Image(systemName: session.isPinned ? "pin.fill" : "pin")
			}
			.buttonStyle(.accessoryBar)
			.accessibilityLabel(session.isPinned ? "Unpin window" : "Pin window")
			.help(session.isPinned ? "Unpin (\(Command.pin.displayString))" : "Pin (\(Command.pin.displayString))")
		}
		.font(.caption)
	}
	
	private func copy(_ text: String) {
		NSPasteboard.general.clearContents()
		NSPasteboard.general.setString(text, forType: .string)
		Logger.dataOperations.info("Text copied")
	}
	
	/// Opens the Settings window on the given tab. The Panel session raises it in front
	/// of a pinned Panel.
	private func showSettings(_ tab: SettingsTab) {
		preferences.settingsTab = tab
		openSettings()
		NSApp.activate()
	}
}

/// Calls back once activity stops for `timeout`. Each poke only moves the
/// deadline; a single waiting task runs until the deadline holds.
@MainActor
private final class IdleTimer {
	private let timeout: Duration
	private var deadline = ContinuousClock.now
	private var waiting: Task<Void, Never>?
	/// The closure from the latest poke. It runs once the timer goes idle.
	private var onIdle: (@MainActor () -> Void)?
	
	init(timeout: Duration) {
		self.timeout = timeout
	}
	
	func poke(onIdle: @escaping @MainActor () -> Void) {
		deadline = .now + timeout
		self.onIdle = onIdle
		guard waiting == nil else { return }
		waiting = Task {
			while ContinuousClock.now < deadline {
				try? await Task.sleep(until: deadline, clock: .continuous)
			}
			waiting = nil
			self.onIdle?()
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
