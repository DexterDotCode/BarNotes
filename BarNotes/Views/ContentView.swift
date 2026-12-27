//
//  ContentView.swift
//  BarNotes
//
//  Created by Tanish Mittal on 26/03/25.
//

import BarNotesCore
import Combine
import OSLog
import SwiftUI


struct ContentView: View {
	/// Height of the areas the bars float in, above and below the note.
	private static let barHeight: CGFloat = 56
	/// Whether VoiceOver is on, now and on each change.
	private static let voiceOver = NSWorkspace.shared.publisher(for: \.isVoiceOverEnabled)
		.receive(on: DispatchQueue.main)
	
	@Environment(Preferences.self) private var preferences
	@Environment(PanelSession.self) private var session
	
	let model: NotesModel
	@State private var editor = EditorController()
	@Environment(\.showSettings) private var showSettings
	@State private var bars: BarsVisibility
	/// Where each Bar is, in global coordinates.
	@State private var barFrames: [BarsVisibility.Bar: CGRect] = [:]
	@FocusState private var focusedBar: BarsVisibility.Bar?
	@State private var copyAnchor = MenuAnchor()
	
	private var theme: ThemeColors { preferences.theme }
	
	init(model: NotesModel, bars: BarsVisibility = BarsVisibility()) {
		self.model = model
		_bars = State(initialValue: bars)
	}
	
	var body: some View {
		note
			.overlay(alignment: .top) {
				if !model.isSearching {
					topBar.barFade(visible: bars.isVisible)
				}
			}
			.overlay(alignment: .bottom) {
				track(.footer, footer).barFade(visible: bars.isVisible || model.isNotSaved)
			}
			.background(theme.background)
			// The Bars are found by position, since a hidden Bar gets no hover events.
			.onContinuousHover(coordinateSpace: .global) { phase in
				switch phase {
				case .active(let location):
					bars.pointerMoved(over: barFrames.first { $0.value.contains(location) }?.key)
				case .ended:
					bars.pointerLeftPanel()
				}
			}
			// The hosting view outlives each close, so `onAppear` would run only once.
			.onChange(of: session.isOpen, initial: true) { _, isOpen in
				if isOpen { bars.panelOpened() }
			}
			.onChange(of: model.isSearching, initial: true) { _, isOpen in bars.searchChanged(isOpen: isOpen) }
			.onChange(of: model.currentID) { bars.activity() }
			.onChange(of: focusedBar) { _, bar in bars.focusMoved(to: bar) }
			.onReceive(Self.voiceOver) { bars.voiceOverChanged(isOn: $0) }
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
						   showsHeadingMarkers: bars.isVisible,
						   barHeight: Self.barHeight,
						   controller: editor,
						   onFontSizeStep: preferences.stepFontSize(by:),
						   focusRequest: model.focusRequest)
		}
	}
	
	private func edit(_ text: String) {
		model.setBody(text)
		bars.activity()
	}
	
	// MARK: Bars
	
	/// Reports where a Bar is and whether keyboard focus is inside it.
	private func track(_ bar: BarsVisibility.Bar, _ content: some View) -> some View {
		content
			.focused($focusedBar, equals: bar)
			.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { barFrames[bar] = $0 }
	}
	
	/// The Bar under the pointer now. A menu swallows pointer movement while it is open, so
	/// the last hover event is stale once it closes.
	private func barUnderPointer() -> BarsVisibility.Bar? {
		guard let location = copyAnchor.pointerLocation else { return nil }
		return barFrames.first { $0.value.contains(location) }?.key
	}
	
	private var topBar: some View {
		HStack {
			track(.formatBar, FormatBar(controller: editor, bars: bars, barUnderPointer: barUnderPointer))
			Spacer()
			track(.pin, pinButton)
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
			bars.menuOpened(on: .footer)
			copyAnchor.openAbove(BarMenu.copy(
				markdown: { copy(model.currentBody) },
				plainText: { copy(MarkdownEditing.plainText(model.currentBody)) }))
			bars.menuClosed(pointerOver: barUnderPointer())
		}
		.buttonStyle(BarButtonStyle(isActive: bars.openMenu == .footer))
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
