import AppKit

/// Where a command applies: anywhere in the Panel, or only while the editor has focus.
enum CommandScope: Sendable {
    case panel, editor
}

/// A key and the exact modifiers that must be held with it.
struct KeyEquivalent: Sendable {
    /// The character as `charactersIgnoringModifiers` reports it.
    var key: Character
    var modifiers: NSEvent.ModifierFlags
}

/// A user-invokable action with its shortcut, label and scope. The single table of
/// shortcuts: key handling, the Format bar, tooltips and the Settings list all read from it.
///
/// Shortcuts match the character a key types, not its physical position, so they
/// follow the user's layout (Dvorak, AZERTY, …).
enum Command: CaseIterable, Sendable {
    // Panel
    case newNote, previousNote, nextNote, search, delete, pin, close, dismiss
    // Editor
    case bold, italic, heading1, heading2, heading3, body
    case bulletedList, numberedList, taskList
    case textSizeUp, textSizeDown, openLink, moveLineUp, moveLineDown

    private static let upArrow = Character(UnicodeScalar(NSUpArrowFunctionKey)!)
    private static let downArrow = Character(UnicodeScalar(NSDownArrowFunctionKey)!)

    /// Every key equivalent that invokes the command. The first is the one shown to the user.
    var keyEquivalents: [KeyEquivalent] {
        switch self {
        case .newNote: [.init(key: "n", modifiers: .command)]
        case .previousNote: [.init(key: "[", modifiers: .command)]
        case .nextNote: [.init(key: "]", modifiers: .command)]
        case .search: [.init(key: "f", modifiers: .command)]
        case .delete: [.init(key: "d", modifiers: .command)]
        case .pin: [.init(key: "p", modifiers: .command)]
        case .close: [.init(key: "w", modifiers: .command)]
        case .dismiss: [.init(key: "\u{1b}", modifiers: [])]
        case .bold: [.init(key: "b", modifiers: .command)]
        case .italic: [.init(key: "i", modifiers: .command)]
        case .heading1: [.init(key: "1", modifiers: [.command, .option])]
        case .heading2: [.init(key: "2", modifiers: [.command, .option])]
        case .heading3: [.init(key: "3", modifiers: [.command, .option])]
        case .body: [.init(key: "0", modifiers: [.command, .option])]
        case .bulletedList: [.init(key: "8", modifiers: [.command, .shift])]
        case .numberedList: [.init(key: "7", modifiers: [.command, .shift])]
        case .taskList: [.init(key: "9", modifiers: [.command, .shift])]
        // "+" is unshifted on some layouts and shifted on others; on US it shares a key with "=".
        case .textSizeUp: [.init(key: "+", modifiers: .command), .init(key: "+", modifiers: [.command, .shift]),
                           .init(key: "=", modifiers: .command)]
        case .textSizeDown: [.init(key: "-", modifiers: .command)]
        case .openLink: [.init(key: "\r", modifiers: .command)]
        case .moveLineUp: [.init(key: Self.upArrow, modifiers: .option)]
        case .moveLineDown: [.init(key: Self.downArrow, modifiers: .option)]
        }
    }

    /// The character of the main key equivalent.
    var key: Character { keyEquivalents[0].key }

    /// The modifiers of the main key equivalent.
    var modifiers: NSEvent.ModifierFlags { keyEquivalents[0].modifiers }

    var label: String {
        switch self {
        case .newNote: "New note"
        case .previousNote: "Previous note"
        case .nextNote: "Next note"
        case .search: "Search notes"
        case .delete: "Delete note"
        case .pin: "Pin window"
        case .close: "Close window"
        case .dismiss: "Leave search / close window"
        case .bold: "Bold"
        case .italic: "Italic"
        case .heading1: "Heading 1"
        case .heading2: "Heading 2"
        case .heading3: "Heading 3"
        case .body: "Body"
        case .bulletedList: "Bulleted list"
        case .numberedList: "Numbered list"
        case .taskList: "Task list"
        case .textSizeUp: "Increase text size"
        case .textSizeDown: "Decrease text size"
        case .openLink: "Open link"
        case .moveLineUp: "Move line up"
        case .moveLineDown: "Move line down"
        }
    }

    var scope: CommandScope {
        switch self {
        case .newNote, .previousNote, .nextNote, .search, .delete, .pin, .close, .dismiss: .panel
        case .bold, .italic, .heading1, .heading2, .heading3, .body, .bulletedList, .numberedList, .taskList,
             .textSizeUp, .textSizeDown, .openLink, .moveLineUp, .moveLineDown: .editor
        }
    }

    /// The shortcut as shown to the user, such as "⌘N".
    var displayString: String {
        var symbols = ""
        if modifiers.contains(.control) { symbols += "⌃" }
        if modifiers.contains(.option) { symbols += "⌥" }
        if modifiers.contains(.shift) { symbols += "⇧" }
        if modifiers.contains(.command) { symbols += "⌘" }
        let name = switch key {
        case "\r": "Return"
        case "\u{1b}": "Esc"
        case Self.upArrow: "↑"
        case Self.downArrow: "↓"
        default: String(key).uppercased()
        }
        return symbols + name
    }

    /// The modifiers that take part in shortcuts. Caps Lock, the numeric pad and the
    /// function key flag never change which command a key means.
    private static let relevantModifiers: NSEvent.ModifierFlags = [.command, .option, .control, .shift]

    /// The command in `scope` whose key equivalent is `characters` with exactly
    /// `modifiers`, or `nil` if none is.
    static func matching(characters: String, modifiers: NSEvent.ModifierFlags, in scope: CommandScope) -> Command? {
        matching(characters: [characters], modifiers: modifiers, in: scope)
    }

    /// The command in `scope` that the first of `candidates` invokes with exactly
    /// `modifiers`, or `nil` if none does.
    static func matching(characters candidates: [String], modifiers: NSEvent.ModifierFlags, in scope: CommandScope) -> Command? {
        let flags = modifiers.intersection(relevantModifiers)
        for characters in candidates.map({ $0.lowercased() }) {
            let found = allCases.first { command in
                command.scope == scope
                    && command.keyEquivalents.contains { $0.modifiers == flags && String($0.key) == characters }
            }
            if let found { return found }
        }
        return nil
    }

    /// The command a key-down event invokes in `scope`, by the characters it types.
    ///
    /// With Shift held, the unshifted character counts too: ⌘⇧7 types "&" on US
    /// layouts and "7" on AZERTY, and both mean the "7" shortcut.
    static func matching(_ event: NSEvent, in scope: CommandScope) -> Command? {
        guard event.type == .keyDown, let characters = event.charactersIgnoringModifiers else { return nil }
        var candidates = [characters]
        if event.modifierFlags.contains(.shift), let unshifted = event.characters(byApplyingModifiers: []) {
            candidates.append(unshifted)
        }
        return matching(characters: candidates, modifiers: event.modifierFlags, in: scope)
    }
}
