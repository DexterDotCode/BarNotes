import AppKit

/// Where a command applies: anywhere in the Panel, or only while the editor has focus.
enum CommandScope: Sendable {
    case panel, editor
}

/// A user-invokable action with its shortcut, label and scope. The single table of
/// shortcuts: key handling and the Settings list both read from it.
///
/// Shortcuts match the character a key types, not its physical position, so they
/// follow the user's layout (Dvorak, AZERTY, …).
enum Command: CaseIterable, Sendable {
    case newNote, previousNote, nextNote, search, delete, pin, close

    /// The character of the key equivalent, as `charactersIgnoringModifiers` reports it.
    var key: Character {
        switch self {
        case .newNote: "n"
        case .previousNote: "["
        case .nextNote: "]"
        case .search: "f"
        case .delete: "d"
        case .pin: "p"
        case .close: "w"
        }
    }

    var modifiers: NSEvent.ModifierFlags {
        switch self {
        case .newNote, .previousNote, .nextNote, .search, .delete, .pin, .close: .command
        }
    }

    var label: String {
        switch self {
        case .newNote: "New note"
        case .previousNote: "Previous note"
        case .nextNote: "Next note"
        case .search: "Search notes"
        case .delete: "Delete note"
        case .pin: "Pin window"
        case .close: "Close window"
        }
    }

    var scope: CommandScope {
        switch self {
        case .newNote, .previousNote, .nextNote, .search, .delete, .pin, .close: .panel
        }
    }

    /// The shortcut as shown to the user, such as "⌘N".
    var displayString: String {
        var symbols = ""
        if modifiers.contains(.control) { symbols += "⌃" }
        if modifiers.contains(.option) { symbols += "⌥" }
        if modifiers.contains(.shift) { symbols += "⇧" }
        if modifiers.contains(.command) { symbols += "⌘" }
        return symbols + String(key).uppercased()
    }

    /// The modifiers that take part in shortcuts. Caps Lock, the numeric pad and the
    /// function key flag never change which command a key means.
    private static let relevantModifiers: NSEvent.ModifierFlags = [.command, .option, .control, .shift]

    /// The command in `scope` whose key equivalent is `characters` with exactly
    /// `modifiers`, or `nil` if none is.
    static func matching(characters: String, modifiers: NSEvent.ModifierFlags, in scope: CommandScope) -> Command? {
        let flags = modifiers.intersection(relevantModifiers)
        let characters = characters.lowercased()
        return allCases.first { $0.scope == scope && $0.modifiers == flags && String($0.key) == characters }
    }

    /// The command a key-down event invokes in `scope`, by the characters it types.
    static func matching(_ event: NSEvent, in scope: CommandScope) -> Command? {
        guard event.type == .keyDown, let characters = event.charactersIgnoringModifiers else { return nil }
        return matching(characters: characters, modifiers: event.modifierFlags, in: scope)
    }
}
