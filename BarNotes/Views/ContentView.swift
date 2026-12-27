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
	/// Height of the areas the bars float in, above and below the note.
	private static let barHeight: CGFloat = 56
	
	@Environment(Preferences.self) private var preferences
	@Environment(PanelSession.self) private var session
	
	let model: NotesModel
	@State private var editor = EditorController()
	@Environment(\.showSettings) private var showSettings
	@State private var barsVisible = true
	@State private var isMenuOpen = false
	@State private var copyAnchor = MenuAnchor()
	@State private var isCopyMenuOpen = false
	@State private var idleTimer = IdleTimer(timeout: .seconds(2.5))
	
	/// The bars stay visible while searching.
	private var showBars: Bool { barsVisible || model.isSearching }
	
	private var theme: ThemeColors { preferences.theme }
	
	var body: some View {
		note
			.overlay(alignment: .top) {
				if !model.isSearching {
					topBar.barFade(visible: showBars)
				}
			}
			.overlay(alignment: .bottom) {
				footer.barFade(visible: showBars || model.isNotSaved)
			}
			.background(theme.background)
			.onContinuousHover { phase in
				if case .active = phase { revealBars() }
			}
			.onAppear(perform: revealBars)
	}
	
	@ViewBuilder private var note: some View {
		if let search = model.search {
			SearchPane(search: search, openHighlighted: model.openHighlighted)
				.padding(.horizontal, 12)
				.padding(.top, 12)
				.padding(.bottom, Self.barHeight)
		} else {
			MarkdownEditor(text: Binding(get: { model.currentBody }, set: { edit($0) }),
						   noteID: model.currentID,
						   fontSize: preferences.fontSize, fontDesign: preferences.fontDesign,
						   textColor: Color(nsColor: .labelColor),
						   showsHeadingMarkers: showBars,
						   barHeight: Self.barHeight,
						   controller: editor,
						   onFontSizeStep: preferences.stepFontSize(by:),
						   focusRequest: model.focusRequest)
		}
	}
	
	private func edit(_ text: String) {
		model.setBody(text)
		revealBars()
	}
	
	/// Shows the bars and hides them again after 2.5 seconds without typing or mouse
	/// movement, but not while one of their menus is open. Each call restarts the
	/// countdown without starting a new task.
	private func revealBars() {
		if !barsVisible { barsVisible = true }
		idleTimer.poke {
			if isMenuOpen || isCopyMenuOpen { revealBars() } else { barsVisible = false }
		}
	}
	
	// MARK: Bars
	
	private var topBar: some View {
		HStack {
			FormatBar(controller: editor, isMenuOpen: $isMenuOpen)
			Spacer()
			pinButton
		}
		.padding(.horizontal, 12)
		.frame(height: Self.barHeight)
		.background { scrollFade(from: .top) }
	}
	
	private var pinButton: some View {
		Button {
			session.isPinned.toggle()
		} label: {
			Image(systemName: session.isPinned ? "pin.fill" : "pin")
				.foregroundStyle(session.isPinned ? Color.accentColor : .primary)
		}
		.buttonStyle(BarButtonStyle())
		.floatingBar()
		.accessibilityLabel(session.isPinned ? "Unpin window" : "Pin window")
		.help(session.isPinned ? "Unpin (\(Command.pin.displayString))" : "Pin (\(Command.pin.displayString))")
	}
	
	private var footer: some View {
		HStack(spacing: 12) {
			HStack(spacing: 1) {
				copyButton
				
				Button("Tip jar", systemImage: "heart") { showSettings(.tips) }
					.buttonStyle(BarButtonStyle())
					.help("Tip jar")
				
				Button("Settings", systemImage: "ellipsis") { showSettings(.basic) }
					.buttonStyle(BarButtonStyle())
					.help("Settings")
			}
			.labelStyle(.iconOnly)
			.floatingBar()
			
			Spacer(minLength: 0)
			
			if model.isNotSaved {
				Label("Not saved", systemImage: "exclamationmark.triangle.fill")
					.fontWeight(.medium)
			} else {
				Text(NoteContent.wordCountLabel(model.wordCount))
					.foregroundStyle(Color.mutedInk)
			}
			HStack(spacing: 6) {
				Circle().fill(theme.mark).frame(width: 7, height: 7)
					.accessibilityHidden(true)
				Text(model.positionLabel)
					.foregroundStyle(Color.mutedInk)
			}
		}
		.font(.system(size: 12))
		.monospacedDigit()
		.lineLimit(1)
		.padding(.horizontal, 12)
		.frame(height: Self.barHeight)
		.background { scrollFade(from: .bottom) }
	}
	
	private var copyButton: some View {
		Button("Copy note", systemImage: "square.on.square") {
			isCopyMenuOpen = true
			copyAnchor.openAbove(BarMenu.copy(
				markdown: { copy(model.currentBody) },
				plainText: { copy(MarkdownEditing.plainText(model.currentBody)) }))
			isCopyMenuOpen = false
		}
		.buttonStyle(BarButtonStyle(isActive: isCopyMenuOpen))
		.background { MenuAnchorView(anchor: copyAnchor) }
		.help("Copy")
	}
	
	/// Fades note text out as it scrolls under a bar, so the bar stays readable.
	private func scrollFade(from edge: UnitPoint) -> some View {
		LinearGradient(stops: [.init(color: theme.barFade, location: 0.6),
							   .init(color: theme.barFade.opacity(0), location: 1)],
					   startPoint: edge, endPoint: edge == .top ? .bottom : .top)
			.allowsHitTesting(false)
	}
	
	private func copy(_ text: String) {
		NSPasteboard.general.clearContents()
		NSPasteboard.general.setString(text, forType: .string)
		Logger.dataOperations.info("Text copied")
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
	func barFade(visible: Bool) -> some View {
		opacity(visible ? 1 : 0)
			.allowsHitTesting(visible)
			.animation(.easeInOut(duration: 0.25), value: visible)
	}
}
