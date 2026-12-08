import CryptoKit
import Foundation
import SwiftData
import Testing
@testable import BarNotes

@MainActor
@Suite struct NotesModelTests {
    final class Clock {
        var now = Date(timeIntervalSince1970: 1_700_000_000)
        func tick() { now = now.addingTimeInterval(60) }
    }

    let clock = Clock()
    let store: NoteStore
    let model: NotesModel

    init() throws {
        let clock = clock
        store = NoteStore(container: try NoteStore.makeContainer(inMemory: true),
                          key: SymmetricKey(size: .bits256), now: { clock.now })
        model = NotesModel(store: store, defaults: UserDefaults(suiteName: "NotesModelTests-\(UUID())")!)
        model.load()
    }

    private func write(_ text: String) {
        model.setBody(text)
        model.flush()
        clock.tick()
    }

    @Test func firstNoteKeepsNumberOneWhenNewNotesAreAdded() {
        write("first")
        model.newNote()
        #expect(model.positionLabel == "2 / 2")
        write("second")
        model.previousNote()
        #expect(model.current?.body == "first")
        #expect(model.positionLabel == "1 / 2")
    }

    @Test func editingDoesNotChangeANotesNumber() {
        write("first")
        model.newNote()
        write("second")
        model.previousNote()
        write("first, edited")
        #expect(model.positionLabel == "1 / 2")
        model.nextNote()
        #expect(model.current?.body == "second")
    }
}
