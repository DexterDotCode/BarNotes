import CryptoKit
import Foundation
import OSLog
import SwiftData

/// Where the single note of earlier versions lives.
public protocol LegacyNoteSource {
    func read() -> String?
    func clear()
}

/// Owns the note lifecycle: create, edit, soft delete, purge, search and migration.
/// Bodies are AES-GCM encrypted with `key` before they reach the database.
@MainActor
public final class NoteStore {
    static let trashRetention: TimeInterval = 30 * 86_400

    /// Fixed id so a legacy note imported twice (for example when clearing the old
    /// Keychain item failed) is recognised instead of duplicated.
    private static let legacyNoteID = UUID(uuidString: "00000000-0000-4000-8000-1E6AC7B01E00")!

    /// Held so the container outlives its main context, which does not keep it alive.
    private let container: ModelContainer
    private let context: ModelContext
    private let key: SymmetricKey
    private let now: () -> Date

    public init(container: ModelContainer, key: SymmetricKey, now: @escaping () -> Date = Date.init) {
        self.container = container
        context = container.mainContext
        self.key = key
        self.now = now
    }

    public static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        try ModelContainer(for: Note.self, configurations: ModelConfiguration("BarNotes", isStoredInMemoryOnly: inMemory))
    }

    // MARK: Reading

    /// Notes that are not deleted, in note list order: newest edit first.
    func activeNotes() throws -> [NoteContent] {
        try fetch(#Predicate<Note> { $0.deletedAt == nil })
    }

    /// Notes that are not deleted, in note number order: oldest created first, tie-broken
    /// by id. Editing a note or adding newer notes never changes a note's place.
    public func notesByNumber() throws -> [NoteContent] {
        try activeNotes().sorted { ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString) }
    }

    /// Notes in "Recently Deleted", most recently deleted first.
    func deletedNotes() throws -> [NoteContent] {
        try fetch(#Predicate<Note> { $0.deletedAt != nil })
            .sorted { ($0.deletedAt ?? .distantPast) > ($1.deletedAt ?? .distantPast) }
    }

    /// Which notes the search pane looks through.
    public enum SearchFilter: Hashable, Sendable { case notes, deleted }

    /// Notes in `filter` containing `query`, ignoring case and surrounding whitespace.
    /// `.notes` come in note list order, `.deleted` most recently deleted first.
    /// Bodies are decrypted in memory.
    func search(_ query: String, in filter: SearchFilter) throws -> [NoteContent] {
        try searchSession().search(query, in: filter)
    }

    /// Decrypts every note once, so a search pane can search on each keystroke without
    /// decrypting again. It does not see changes made after it was opened.
    public func searchSession() throws -> SearchSession {
        SearchSession(notes: try activeNotes(), deleted: try deletedNotes())
    }

    /// Decrypted notes held in memory for the life of one search pane (ADR-0001).
    public struct SearchSession: Sendable {
        fileprivate let notes: [NoteContent]
        fileprivate let deleted: [NoteContent]

        /// Same rules as `NoteStore.search(_:in:)`, over the notes read when the session opened.
        public func search(_ query: String, in filter: SearchFilter) -> [NoteContent] {
            let candidates = filter == .notes ? notes : deleted
            let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return candidates }
            return candidates.filter { $0.body.localizedStandardContains(trimmed) }
        }
    }

    // MARK: Writing

    @discardableResult
    public func create(body: String = "") throws -> NoteContent {
        let note = Note(id: UUID(), createdAt: now(), encryptedBody: try encrypt(body))
        context.insert(note)
        try save()
        return try content(of: note)
    }

    /// Returns the saved note, or nil when there is no note with `id`.
    @discardableResult
    public func update(id: UUID, body: String) throws -> NoteContent? {
        guard let note = try find(id) else { return nil }
        note.encryptedBody = try encrypt(body)
        note.editedAt = now()
        try save()
        return try content(of: note)
    }

    /// Moves the note to Recently Deleted, or discards it for good if it is a Blank note.
    public func delete(id: UUID) throws {
        guard let note = try find(id) else { return }
        if try content(of: note).isBlank {
            context.delete(note)
        } else {
            note.deletedAt = now()
        }
        try save()
    }

    public func restore(id: UUID) throws {
        guard let note = try find(id) else { return }
        note.deletedAt = nil
        try save()
    }

    /// Permanently removes notes deleted more than 30 days ago.
    public func purgeExpired() throws {
        let cutoff = now().addingTimeInterval(-Self.trashRetention)
        // Filtered in memory so the predicate stays a plain nil check.
        for note in try context.fetch(FetchDescriptor<Note>(predicate: #Predicate { $0.deletedAt != nil })) {
            if let deletedAt = note.deletedAt, deletedAt < cutoff { context.delete(note) }
        }
        try save()
    }

    /// Removes the note for good if it is a Blank note. Returns whether it did.
    @discardableResult
    public func discardIfBlank(id: UUID) throws -> Bool {
        guard let note = try find(id), try content(of: note).isBlank else { return false }
        context.delete(note)
        try save()
        return true
    }

    // MARK: Migration

    /// Imports the single note of earlier versions, then clears it. The legacy copy is
    /// only cleared after the import is saved and reads back, so a failure keeps it.
    public func migrateLegacyNote(from legacy: some LegacyNoteSource) throws {
        guard let text = legacy.read(), !NoteContent.isBlank(text) else { return }
        if try find(Self.legacyNoteID) == nil {
            let note = Note(id: Self.legacyNoteID, createdAt: now(), encryptedBody: try encrypt(text))
            context.insert(note)
            try save()
            guard try content(of: note).body == text else { return }
        }
        legacy.clear()
    }

    // MARK: Internals

    private func fetch(_ predicate: Predicate<Note>) throws -> [NoteContent] {
        var descriptor = FetchDescriptor<Note>(predicate: predicate)
        descriptor.sortBy = [SortDescriptor(\.editedAt, order: .reverse), SortDescriptor(\.createdAt, order: .reverse)]
        return try context.fetch(descriptor).compactMap { note in
            do { return try content(of: note) } catch {
                Logger.dataOperations.error("Skipping note that failed to decrypt")
                return nil
            }
        }
    }

    private func find(_ id: UUID) throws -> Note? {
        var descriptor = FetchDescriptor<Note>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    /// Saves, or rolls the context back so the store always matches the disk and a failed
    /// write is not carried out later by an unrelated save.
    private func save() throws {
        do { try context.save() } catch {
            context.rollback()
            throw error
        }
    }

    private func content(of note: Note) throws -> NoteContent {
        NoteContent(id: note.id, body: try decrypt(note.encryptedBody), createdAt: note.createdAt,
                    editedAt: note.editedAt, deletedAt: note.deletedAt)
    }

    private func encrypt(_ body: String) throws -> Data {
        try AES.GCM.seal(Data(body.utf8), using: key).combined!
    }

    private func decrypt(_ data: Data) throws -> String {
        String(decoding: try AES.GCM.open(AES.GCM.SealedBox(combined: data), using: key), as: UTF8.self)
    }
}
