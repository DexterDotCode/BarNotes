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
        let equivalents = Command.allCases.filter { $0.scope == scope }.map { "\($0.modifiers.rawValue)-\($0.key)" }
        #expect(Set(equivalents).count == equivalents.count)
    }

    @Test(arguments: [
        (Command.newNote, "⌘N"),
        (.previousNote, "⌘["),
        (.nextNote, "⌘]"),
        (.search, "⌘F"),
        (.delete, "⌘D"),
        (.pin, "⌘P"),
        (.close, "⌘W"),
    ])
    func displayString(command: Command, expected: String) {
        #expect(command.displayString == expected)
    }

    @Test func settingsListShowsEveryPanelCommand() {
        for command in Command.allCases where command.scope == .panel {
            #expect(ShortcutList.items.contains { $0.action == command.label && $0.keys == command.displayString })
        }
    }
}
