import CryptoKit
import Foundation
import SwiftData
import Testing
@testable import BarNotesCore

@MainActor
@Suite struct NoteStoreTests {
    final class Clock {
        var now = Date(timeIntervalSince1970: 1_700_000_000)
        func advance(days: Double = 0, seconds: Double = 0) {
            now = now.addingTimeInterval(days * 86_400 + seconds)
        }
    }

    final class FakeLegacy: LegacyNoteSource {
        var text: String?
        init(_ text: String?) { self.text = text }
        func read() -> String? { text }
        func clear() { text = nil }
    }

    let clock = Clock()
    let container: ModelContainer
    let store: NoteStore

    init() throws {
        container = try NoteStore.makeContainer(inMemory: true)
        let clock = clock
        store = NoteStore(container: container, key: SymmetricKey(size: .bits256), now: { clock.now })
    }

    @Test func aFailedUpdateRollsBack() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "NoteStoreTests-\(UUID())")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "notes.store")
        let key = SymmetricKey(size: .bits256)
        let writable = try ModelContainer(for: Note.self, configurations: ModelConfiguration(url: url))
        let note = try NoteStore(container: writable, key: key).create(body: "old")

        let readOnly = NoteStore(container: try ModelContainer(
            for: Note.self, configurations: ModelConfiguration(url: url, allowsSave: false)), key: key)
        #expect(throws: (any Error).self) { try readOnly.update(id: note.id, body: "new") }
        #expect(try readOnly.activeNotes().map(\.body) == ["old"])
    }

    @Test func updateReturnsTheSavedNote() throws {
        let note = try store.create(body: "old")
        clock.advance(seconds: 10)
        let saved = try store.update(id: note.id, body: "new")
        #expect(saved?.body == "new")
        #expect(saved?.editedAt == clock.now)
    }

    @Test func createdNoteReadsBack() throws {
        let note = try store.create(body: "buy milk")
        #expect(try store.activeNotes().map(\.body) == ["buy milk"])
        #expect(try store.activeNotes().first?.id == note.id)
    }

    @Test func bodyIsEncryptedAtRestAndNeedsTheKey() throws {
        _ = try store.create(body: "top secret plan")
        let stored = try container.mainContext.fetch(FetchDescriptor<Note>())
        #expect(stored.count == 1)
        #expect(stored[0].encryptedBody.range(of: Data("top secret".utf8)) == nil)

        let stranger = NoteStore(container: container, key: SymmetricKey(size: .bits256), now: { Date() })
        #expect(try stranger.activeNotes().isEmpty)
    }

    @Test func notesAreOrderedByLastEditedAndEditingMovesToTop() throws {
        let first = try store.create(body: "first")
        clock.advance(seconds: 10)
        let second = try store.create(body: "second")
        #expect(try store.activeNotes().map(\.id) == [second.id, first.id])

        clock.advance(seconds: 10)
        try store.update(id: first.id, body: "first, edited")
        #expect(try store.activeNotes().map(\.body) == ["first, edited", "second"])
    }

    @Test func notesByNumberAreOldestCreatedFirstAndIgnoreEdits() throws {
        let first = try store.create(body: "first")
        clock.advance(seconds: 10)
        let second = try store.create(body: "second")
        clock.advance(seconds: 10)
        try store.update(id: first.id, body: "first, edited")
        let gone = try store.create(body: "gone")
        try store.delete(id: gone.id)

        #expect(try store.notesByNumber().map(\.id) == [first.id, second.id])
    }

    @Test func notesCreatedAtTheSameMomentAreNumberedById() throws {
        let a = try store.create(body: "a")
        let b = try store.create(body: "b")
        let expected = [a, b].sorted { $0.id.uuidString < $1.id.uuidString }.map(\.id)
        #expect(try store.notesByNumber().map(\.id) == expected)
    }

    @Test func deleteHidesAndRestoreReturns() throws {
        let note = try store.create(body: "oops")
        try store.delete(id: note.id)
        #expect(try store.activeNotes().isEmpty)
        #expect(try store.deletedNotes().map(\.id) == [note.id])

        try store.restore(id: note.id)
        #expect(try store.activeNotes().map(\.id) == [note.id])
        #expect(try store.deletedNotes().isEmpty)
    }

    @Test func purgeRemovesOnlyNotesDeletedOverThirtyDaysAgo() throws {
        let old = try store.create(body: "old")
        let recent = try store.create(body: "recent")
        try store.delete(id: old.id)
        clock.advance(days: 20)
        try store.delete(id: recent.id)
        clock.advance(days: 11)   // old: 31 days deleted, recent: 11 days

        try store.purgeExpired()
        #expect(try store.deletedNotes().map(\.id) == [recent.id])
    }

    @Test func searchMatchesAcrossNotesAndSkipsDeleted() throws {
        _ = try store.create(body: "Grocery list: apples")
        _ = try store.create(body: "meeting notes")
        let gone = try store.create(body: "apple pie recipe")
        try store.delete(id: gone.id)

        #expect(try store.search("APPLE", in: .notes).map(\.body) == ["Grocery list: apples"])
        #expect(try store.search("zzz", in: .notes).isEmpty)
    }

    @Test func searchingNotesListsNewestEditedFirst() throws {
        let older = try store.create(body: "apple one")
        clock.advance(seconds: 10)
        let newer = try store.create(body: "apple two")
        clock.advance(seconds: 10)
        _ = try store.create(body: "pear")
        #expect(try store.search("apple", in: .notes).map(\.id) == [newer.id, older.id])

        clock.advance(seconds: 10)
        try store.update(id: older.id, body: "apple one, edited")
        #expect(try store.search("apple", in: .notes).map(\.id) == [older.id, newer.id])
    }

    @Test func searchingRecentlyDeletedListsMostRecentlyDeletedFirstAndSkipsActive() throws {
        let deletedFirst = try store.create(body: "apple one")
        let deletedLast = try store.create(body: "apple two")
        _ = try store.create(body: "apple active")
        try store.delete(id: deletedFirst.id)
        clock.advance(seconds: 10)
        try store.delete(id: deletedLast.id)

        #expect(try store.search("apple", in: .deleted).map(\.id) == [deletedLast.id, deletedFirst.id])
    }

    @Test(arguments: [NoteStore.SearchFilter.notes, .deleted])
    func searchIgnoresSurroundingSpaces(filter: NoteStore.SearchFilter) throws {
        let apple = try store.create(body: "apple pie")
        let pear = try store.create(body: "pear tart")
        if filter == .deleted {
            try store.delete(id: apple.id)
            try store.delete(id: pear.id)
        }
        #expect(try store.search("  apple \n", in: filter).map(\.id) == [apple.id])
        #expect(try Set(store.search("   ", in: filter).map(\.id)) == [apple.id, pear.id])
    }

    @Test func searchSessionReadsNotesOnceWhenOpened() throws {
        let kept = try store.create(body: "apple pie")
        let gone = try store.create(body: "apple tart")
        try store.delete(id: gone.id)
        let session = try store.searchSession()

        try store.update(id: kept.id, body: "pear pie")
        _ = try store.create(body: "apple crumble")

        #expect(session.search(" apple ", in: .notes).map(\.body) == ["apple pie"])
        #expect(session.search("apple", in: .deleted).map(\.id) == [gone.id])
        #expect(try store.searchSession().search("apple", in: .notes).map(\.body) == ["apple crumble"])
    }

    @Test func blankNotesAreDiscarded() throws {
        let blank = try store.create(body: "")
        let spaces = try store.create(body: "  \n ")
        let real = try store.create(body: "hi")

        #expect(try store.discardIfBlank(id: blank.id))
        #expect(try store.discardIfBlank(id: spaces.id))
        #expect(try !store.discardIfBlank(id: real.id))
        #expect(try store.activeNotes().map(\.id) == [real.id])
        #expect(try store.deletedNotes().isEmpty)
    }

    @Test(arguments: [("", true), ("  \n\t ", true), ("hi", false), ("  - ", false)])
    func blankRule(body: String, isBlank: Bool) {
        #expect(NoteContent.isBlank(body) == isBlank)
    }

    @Test func deletingABlankNoteDiscardsItInsteadOfKeepingIt() throws {
        let blank = try store.create(body: " \n")
        let real = try store.create(body: "hi")
        try store.delete(id: blank.id)
        try store.delete(id: real.id)
        #expect(try store.activeNotes().isEmpty)
        #expect(try store.deletedNotes().map(\.id) == [real.id])
    }

    @Test func migrationImportsLegacyNoteOnce() throws {
        let legacy = FakeLegacy("my old note")
        try store.migrateLegacyNote(from: legacy)
        try store.migrateLegacyNote(from: legacy)
        #expect(try store.activeNotes().map(\.body) == ["my old note"])
        #expect(legacy.text == nil)
    }

    @Test func migrationIgnoresMissingOrBlankLegacyNote() throws {
        try store.migrateLegacyNote(from: FakeLegacy(nil))
        try store.migrateLegacyNote(from: FakeLegacy("  \n"))
        #expect(try store.activeNotes().isEmpty)
    }

    @Test func titleAndSnippetComeFromTheBody() {
        let note = NoteContent(id: UUID(), body: "## Shopping\n\n- milk\n- eggs", createdAt: .now, editedAt: .now, deletedAt: nil)
        #expect(note.title == "Shopping")
        #expect(note.snippet == "- milk - eggs")
        #expect(NoteContent(id: UUID(), body: " \n", createdAt: .now, editedAt: .now, deletedAt: nil).title == "New Note")
    }
}

@MainActor
@Suite struct OnDiskNoteStoreTests {
    /// The real app uses an on-disk SQLite store, which rejects some predicates that an
    /// in-memory store tolerates.
    @Test func purgeWorksOnAnOnDiskStore() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "notes-\(UUID().uuidString).store")
        defer {
            for suffix in ["", "-wal", "-shm"] {
                try? FileManager.default.removeItem(at: URL(filePath: url.path + suffix))
            }
        }
        let container = try ModelContainer(for: Note.self, configurations: ModelConfiguration(url: url))
        var now = Date(timeIntervalSince1970: 1_700_000_000)
        let store = NoteStore(container: container, key: SymmetricKey(size: .bits256), now: { now })

        let note = try store.create(body: "gone soon")
        try store.delete(id: note.id)
        now.addTimeInterval(31 * 86_400)
        try store.purgeExpired()
        #expect(try store.deletedNotes().isEmpty)
    }
}

@MainActor
@Suite struct NoteStoreLifetimeTests {
    private func makeStoreAlone() throws -> NoteStore {
        // The container is a local that goes out of scope, as it does in the app.
        NoteStore(container: try NoteStore.makeContainer(inMemory: true), key: SymmetricKey(size: .bits256))
    }

    @Test func storeKeepsItsContainerAlive() throws {
        let store = try makeStoreAlone()
        try store.create(body: "still here")
        #expect(try store.activeNotes().count == 1)
    }
}
