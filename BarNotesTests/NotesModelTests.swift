@testable import BarNotesCore
import CryptoKit
import Foundation
import SwiftData
import Testing
@testable import BarNotes

@MainActor
@Suite final class NotesModelTests {
    final class Clock {
        var now = Date(timeIntervalSince1970: 1_700_000_000)
        func tick() { now = now.addingTimeInterval(60) }
    }

    final class FakeLegacy: LegacyNoteSource {
        var text: String?
        init(_ text: String?) { self.text = text }
        func read() -> String? { text }
        func clear() { text = nil }
    }

    let clock = Clock()
    let store: NoteStore
    let suiteName = "NotesModelTests-\(UUID())"
    let defaults: UserDefaults
    let model: NotesModel

    init() throws {
        let clock = clock
        store = NoteStore(container: try NoteStore.makeContainer(inMemory: true),
                          key: SymmetricKey(size: .bits256), now: { clock.now })
        defaults = UserDefaults(suiteName: suiteName)!
        model = NotesModel(store: store, defaults: defaults, saveDelay: .milliseconds(10))
        model.load()
    }

    deinit {
        UserDefaults().removePersistentDomain(forName: suiteName)
    }

    /// An empty store sharing this test's clock, for tests that control what `load()` sees.
    private func emptyStore() throws -> NoteStore {
        let clock = clock
        return NoteStore(container: try NoteStore.makeContainer(inMemory: true),
                         key: SymmetricKey(size: .bits256), now: { clock.now })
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

    @Test func editIsSavedAfterTheSaveDelayWithoutFlush() async throws {
        model.setBody("typed")
        #expect(try store.activeNotes().map(\.body) == [""])
        for _ in 0..<200 where try store.activeNotes().first?.body != "typed" {
            try await Task.sleep(for: .milliseconds(5))
        }
        #expect(try store.activeNotes().map(\.body) == ["typed"])
    }

    @Test func flushSavesAtOnce() throws {
        let slow = NotesModel(store: store, defaults: defaults, saveDelay: .seconds(60))
        slow.load()
        slow.setBody("now")
        slow.flush()
        #expect(try store.activeNotes().map(\.body) == ["now"])
    }

    @Test func searchShowsEditsTypedBeforeItOpened() {
        model.setBody("unsaved apple")
        model.startSearch()
        model.query = "apple"
        #expect(model.results.map(\.body) == ["unsaved apple"])
    }

    @Test func typingASearchQueryReusesTheNotesReadWhenSearchOpened() throws {
        write("apple pie")
        model.startSearch()
        _ = try store.create(body: "apple tart")
        model.query = "apple"
        #expect(model.results.map(\.body) == ["apple pie"])
    }

    @Test func openingARecentlyDeletedResultRestoresAndShowsIt() throws {
        write("keep")
        model.newNote()
        write("bring back")
        let deleted = try #require(model.currentID)
        model.deleteCurrent()

        model.startSearch()
        model.filter = .deleted
        model.query = " back "
        #expect(model.results.map(\.id) == [deleted])
        model.openHighlighted()

        #expect(model.currentID == deleted)
        #expect(model.current?.body == "bring back")
        #expect(!model.isSearching)
        #expect(try store.deletedNotes().isEmpty)
        #expect(model.positionLabel == "2 / 2")
    }

    @Test func deletingTheCurrentNoteShowsTheNextNewerNote() {
        write("one")
        model.newNote()
        write("two")
        model.newNote()
        write("three")
        model.previousNote()

        model.deleteCurrent()
        #expect(model.current?.body == "three")
        #expect(model.positionLabel == "2 / 2")
    }

    @Test func deletingTheNewestNoteShowsTheOneBeforeIt() {
        write("one")
        model.newNote()
        write("two")

        model.deleteCurrent()
        #expect(model.current?.body == "one")
        #expect(model.positionLabel == "1 / 1")
    }

    @Test func deletingTheOnlyNoteShowsANewNote() throws {
        write("only")
        model.deleteCurrent()
        #expect(model.current?.body == "")
        #expect(model.positionLabel == "1 / 1")
        #expect(try store.deletedNotes().map(\.body) == ["only"])
    }

    @Test func loadShowsTheLastViewedNote() throws {
        let store = try emptyStore()
        let older = try store.create(body: "older")
        clock.tick()
        _ = try store.create(body: "newer")
        NotesModel(store: store, defaults: defaults).open(older.id)

        let reopened = NotesModel(store: store, defaults: defaults)
        reopened.load()
        #expect(reopened.current?.body == "older")
    }

    @Test func loadFallsBackToTheNewestNoteByNumberWhenTheLastViewedIsGone() throws {
        let store = try emptyStore()
        let oldest = try store.create(body: "oldest")
        clock.tick()
        let viewed = try store.create(body: "viewed")
        clock.tick()
        _ = try store.create(body: "newest")
        clock.tick()
        try store.update(id: oldest.id, body: "oldest, edited last")
        NotesModel(store: store, defaults: defaults).open(viewed.id)
        try store.delete(id: viewed.id)

        let reopened = NotesModel(store: store, defaults: defaults)
        reopened.load()
        #expect(reopened.current?.body == "newest")
        #expect(reopened.positionLabel == "2 / 2")
    }

    @Test func loadOnAnEmptyStoreShowsANewNote() throws {
        let store = try emptyStore()
        let fresh = NotesModel(store: store, defaults: defaults)
        fresh.load()
        #expect(fresh.current?.body == "")
        #expect(try store.activeNotes().count == 1)
    }

    @Test func loadDoesNotImportTheLegacyNote() throws {
        let store = try emptyStore()
        let legacy = FakeLegacy("my old note")
        let fresh = NotesModel(store: store, defaults: defaults, legacyNotes: legacy)
        fresh.load()
        #expect(try store.activeNotes().map(\.body) == [""])
        #expect(legacy.text == "my old note")
    }

    @Test func startupMaintenanceImportsTheLegacyNoteBeforeLoad() throws {
        let store = try emptyStore()
        let legacy = FakeLegacy("my old note")
        let fresh = NotesModel(store: store, defaults: defaults, legacyNotes: legacy)
        fresh.performStartupMaintenance()
        fresh.load()
        #expect(fresh.current?.body == "my old note")
        #expect(fresh.positionLabel == "1 / 1")
        #expect(legacy.text == nil)
    }

    // MARK: Blank notes

    @Test func deletingABlankNoteDiscardsItAndShowsTheNearestNote() throws {
        write("first")
        model.newNote()
        write("second")
        model.newNote()
        write("  \n ")
        model.deleteCurrent()
        #expect(model.current?.body == "second")
        #expect(model.positionLabel == "2 / 2")
        #expect(try store.deletedNotes().isEmpty)
    }

    @Test func deletingTheOnlyNoteWhenBlankShowsANewNote() throws {
        let blank = try #require(model.currentID)
        model.deleteCurrent()
        #expect(model.currentID != nil)
        #expect(model.currentID != blank)
        #expect(model.current?.body == "")
        #expect(model.positionLabel == "1 / 1")
        #expect(try store.deletedNotes().isEmpty)
    }

    @Test func deletingANonBlankNoteMovesItToRecentlyDeleted() throws {
        write("keep me")
        model.deleteCurrent()
        #expect(try store.deletedNotes().map(\.body) == ["keep me"])
        #expect(model.current?.body == "")
    }

    @Test func newNoteOnABlankNoteStaysOnIt() {
        write("first")
        model.newNote()
        let blank = model.currentID
        model.newNote()
        #expect(model.currentID == blank)
        #expect(model.positionLabel == "2 / 2")
    }

    @Test func movingAwayFromABlankNoteDiscardsIt() throws {
        write("first")
        model.newNote()
        model.previousNote()
        #expect(model.current?.body == "first")
        #expect(model.positionLabel == "1 / 1")
        #expect(try store.deletedNotes().isEmpty)
    }
}
