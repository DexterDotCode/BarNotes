//
//  MenuBarIcon.swift
//  BarNotes
//
//  Created by Tanish Mittal on 29/07/25.
//

import Foundation


enum MenuBarIcon: String, CaseIterable, Identifiable {
	case circle, pencil, pencilTip, pencilOutline, page, paperClip, pencilAndScribble, scribble, cursor, card, sparkle
	
	/// The icons Settings offers.
	static let offered: [MenuBarIcon] = [.cursor, .card, .pencil, .sparkle]
	
	/// The offered icons, plus `current` when it is one that earlier versions offered.
	static func choices(current: MenuBarIcon) -> [MenuBarIcon] {
		offered.contains(current) ? offered : offered + [current]
	}
	
	var id: Self { self }
	
	var icon: String {
		switch self {
			case .circle: "inset.filled.circle"
			case .pencil: "pencil"
			case .pencilTip: "pencil.tip"
			case .pencilOutline: "pencil.and.outline"
			case .page: "text.page"
			case .pencilAndScribble: "scribble.variable"
			case .paperClip: "paperclip"
			case .scribble: "pencil.and.scribble"
			case .cursor: "character.cursor.ibeam"
			case .card: "note.text"
			case .sparkle: "sparkle"
		}
	}
	
	var label: String {
		switch self {
			case .circle: "Circle"
			case .pencil: "Pencil"
			case .pencilTip: "Pencil tip"
			case .pencilOutline: "Pencil and outline"
			case .page: "Page"
			case .pencilAndScribble: "Scribble"
			case .paperClip: "Paper clip"
			case .scribble: "Pencil and scribble"
			case .cursor: "A and text cursor"
			case .card: "Card"
			case .sparkle: "Sparkle"
		}
	}
}
