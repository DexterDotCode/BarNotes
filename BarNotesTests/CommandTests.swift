import AppKit
import Testing
@testable import BarNotes

@MainActor
@Suite struct CommandTests {
    /// A key-down event as AppKit would deliver it. The key code is the physical key,
    /// `characters` is what the user's layout types on it.
    private func keyDown(_ characters: String, keyCode: UInt16, modifiers: NSEvent.ModifierFlags) -> NSEvent {
        NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: modifiers,
                         timestamp: 0, windowNumber: 0, context: nil,
                         characters: characters, charactersIgnoringModifiers: characters,
                         isARepeat: false, keyCode: keyCode)!
    }

    @Test(arguments: [
        ("n", Command.newNote),
        ("[", .previousNote),
        ("]", .nextNote),
        ("f", .search),
        ("d", .delete),
        ("p", .pin),
        ("w", .close),
    ])
    func panelCommandResolvesFromItsCharacter(character: String, expected: Command) {
        #expect(Command.matching(characters: character, modifiers: .command, in: .panel) == expected)
    }

    @Test(arguments: Command.allCases)
    func everyCommandResolvesFromItsOwnKeyEquivalent(command: Command) {
        let found = Command.matching(characters: String(command.key), modifiers: command.modifiers, in: command.scope)
        #expect(found == command)
    }

    /// On Dvorak the key QWERTY calls B (key code 11) types "x", and the key QWERTY calls
    /// N (45) types "b". What counts is the character, not where the key sits.
    @Test func eventMatchesByCharacterNotKeyPosition() {
        let dvorakN = keyDown("n", keyCode: 37, modifiers: .command)   // QWERTY L position
        #expect(Command.matching(dvorakN, in: .panel) == .newNote)

        let dvorakB = keyDown("b", keyCode: 45, modifiers: .command)   // QWERTY N position
        #expect(Command.matching(dvorakB, in: .panel) == nil)
    }

    @Test func capsLockAndOtherModifiersAreHandled() {
        #expect(Command.matching(keyDown("N", keyCode: 45, modifiers: [.command, .capsLock]), in: .panel) == .newNote)
        #expect(Command.matching(keyDown("n", keyCode: 45, modifiers: [.command, .option]), in: .panel) == nil)
        #expect(Command.matching(keyDown("n", keyCode: 45, modifiers: []), in: .panel) == nil)
    }

    @Test(arguments: [CommandScope.panel, .editor])
    func noTwoCommandsInAScopeShareAKeyEquivalent(scope: CommandScope) {
        let equivalents = Command.allCases.filter { $0.scope == scope }
            .flatMap(\.keyEquivalents).map { "\($0.modifiers.rawValue)-\($0.key)" }
        #expect(Set(equivalents).count == equivalents.count)
    }

    @Test(arguments: Command.allCases)
    func everyKeyEquivalentResolvesToItsCommand(command: Command) {
        for equivalent in command.keyEquivalents {
            let found = Command.matching(characters: String(equivalent.key), modifiers: equivalent.modifiers, in: command.scope)
            #expect(found == command)
        }
    }

    nonisolated private static let editorKeys: [(String, NSEvent.ModifierFlags, Command)] = [
        ("b", .command, Command.bold),
        ("i", .command, .italic),
        ("0", [.command, .option], .body),
        ("1", [.command, .option], .heading1),
        ("2", [.command, .option], .heading2),
        ("3", [.command, .option], .heading3),
        ("8", [.command, .shift], .bulletedList),
        ("7", [.command, .shift], .numberedList),
        ("9", [.command, .shift], .taskList),
        ("+", .command, .textSizeUp),
        ("=", .command, .textSizeUp),
        ("+", [.command, .shift], .textSizeUp),
        ("-", .command, .textSizeDown),
        ("\r", .command, .openLink),
        ("\u{F700}", .option, .moveLineUp),
        ("\u{F701}", .option, .moveLineDown),
    ]

    @Test(arguments: editorKeys)
    func editorCommandResolvesFromItsCharacter(character: String, modifiers: NSEvent.ModifierFlags, expected: Command) {
        #expect(Command.matching(characters: character, modifiers: modifiers, in: .editor) == expected)
    }

    /// Arrow keys carry the numeric pad and function flags; they must not stop ⌥↑ matching.
    @Test func arrowKeyFlagsAreIgnored() {
        let up = keyDown("\u{F700}", keyCode: 126, modifiers: [.option, .numericPad, .function])
        #expect(Command.matching(up, in: .editor) == .moveLineUp)
    }

    /// ⌘⇧7 types "&" on US and Dvorak, but "7" on AZERTY. The unshifted character
    /// counts too, so the digit matches on either.
    @Test func shiftedDigitMatchesByEitherCharacter() {
        #expect(Command.matching(characters: ["&", "7"], modifiers: [.command, .shift], in: .editor) == .numberedList)
        #expect(Command.matching(characters: ["7", "è"], modifiers: [.command, .shift], in: .editor) == .numberedList)
        #expect(Command.matching(characters: ["(", "8"], modifiers: [.command, .shift], in: .editor) == .bulletedList)
    }

    @Test func dvorakBoldIsNotNewNote() {
        let dvorakB = keyDown("b", keyCode: 45, modifiers: .command)   // QWERTY N position
        #expect(Command.matching(dvorakB, in: .editor) == .bold)
        #expect(Command.matching(dvorakB, in: .panel) == nil)
    }

    /// Esc is not a user-assignable shortcut. The Panel adapter handles it, so it can
    /// leave the key to an input method that is composing.
    @Test func escapeIsNotACommand() {
        #expect(Command.matching(characters: "\u{1b}", modifiers: [], in: .panel) == nil)
        #expect(Command.matching(characters: "\u{1b}", modifiers: [], in: .editor) == nil)
    }

    @Test(arguments: [
        (Command.newNote, "⌘N"),
        (.previousNote, "⌘["),
        (.nextNote, "⌘]"),
        (.search, "⌘F"),
        (.delete, "⌘D"),
        (.pin, "⌘P"),
        (.close, "⌘W"),
        (.bold, "⌘B"),
        (.heading1, "⌥⌘1"),
        (.numberedList, "⇧⌘7"),
        (.textSizeUp, "⌘+"),
        (.textSizeDown, "⌘-"),
        (.openLink, "⌘Return"),
        (.moveLineUp, "⌥↑"),
        (.moveLineDown, "⌥↓"),
    ])
    func displayString(command: Command, expected: String) {
        #expect(command.displayString == expected)
    }

    @Test(arguments: Command.allCases)
    func settingsListShowsEveryCommand(command: Command) {
        #expect(ShortcutList.items.contains { $0.action == command.label && $0.keys == command.displayString })
    }

    /// Only Esc and indent / outdent are written by hand: they are handled by the Panel
    /// and the text view, not by commands.
    @Test func settingsListHasNoOtherHandWrittenRows() {
        #expect(ShortcutList.items.count == Command.allCases.count + 2)
        #expect(ShortcutList.items.contains { $0.keys == "Esc" })
        #expect(ShortcutList.items.contains { $0.keys == "Tab  ⇧Tab" })
    }
}
