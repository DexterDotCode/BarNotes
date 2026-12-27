/// The keys the app responds to, for the read-only lists in Settings. Every row comes
/// from the Command table except Esc, which the Panel handles, and indent and outdent,
/// which are text view bindings.
enum ShortcutList {
	typealias Item = (action: String, keys: String)
	
	struct Section {
		let title: String
		let items: [Item]
	}
	
	private static let editingCommands: [Command] = [.openLink, .moveLineUp, .moveLineDown]
	
	static let notes = Section(title: "Notes and window", items: rows { $0.scope == .panel })
	static let editing = Section(
		title: "Editing",
		items: rows { editingCommands.contains($0) }
			+ [("Leave search / close window", "esc"), ("Indent / outdent", "tab  ⇧tab")])
	/// Every other editor command, so a new command always shows up somewhere.
	static let formatting = Section(
		title: "Formatting", items: rows { $0.scope == .editor && !editingCommands.contains($0) })
	
	static let items: [Item] = notes.items + editing.items + formatting.items
	
	private static func rows(where isIncluded: (Command) -> Bool) -> [Item] {
		Command.allCases.filter(isIncluded).map { ($0.label, $0.displayString) }
	}
}
