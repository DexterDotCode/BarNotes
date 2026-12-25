//
//  ThemeColors.swift
//  BarNotes
//
//  Created by Tanish Mittal on 28/03/25.
//

import SwiftUI


/// The paper colours a note can have, in the order Settings shows them. Raw values are
/// stored, so the colours that replaced older ones keep the older names.
enum ThemeColors: String, CaseIterable, Identifiable {
	case paper
	case butter = "yellow"
	case mint = "green"
	case lilac = "purple"
	case peach
	case sky = "blue"
	case rose = "pink"
	case lime
	case translucent
	
	var id: Self { self }
	
	/// The colour for a stored raw value. Indigo is gone, and Lilac is its closest match.
	init?(stored: String) {
		self.init(rawValue: stored == "indigo" ? "purple" : stored)
	}
	
	var label: String {
		switch self {
			case .paper: "Paper"
			case .butter: "Butter"
			case .mint: "Mint"
			case .lilac: "Lilac"
			case .peach: "Peach"
			case .sky: "Sky"
			case .rose: "Rose"
			case .lime: "Lime"
			case .translucent: "Translucent"
		}
	}
	
	var background: Color {
		switch self {
			case .paper: .notePaper
			case .butter: .noteButter
			case .mint: .noteMint
			case .lilac: .noteLilac
			case .peach: .notePeach
			case .sky: .noteSky
			case .rose: .noteRose
			case .lime: .noteLime
			case .translucent: .clear
		}
	}
	
	/// A stronger tone of the same hue, for the dot beside the note number.
	var mark: Color {
		switch self {
			case .paper, .translucent: .markPaper
			case .butter: .markButter
			case .mint: .markMint
			case .lilac: .markLilac
			case .peach: .markPeach
			case .sky: .markSky
			case .rose: .markRose
			case .lime: .markLime
		}
	}
	
	/// What note text fades into as it scrolls under the bars.
	var barFade: Color {
		self == .translucent ? Color(nsColor: .windowBackgroundColor).opacity(0.85) : background
	}
}
