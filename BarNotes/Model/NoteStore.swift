import CryptoKit
import Foundation
import OSLog
import SwiftData

/// Where the single note of earlier versions lives.
protocol LegacyNoteSource {
    func read() -> String?
    func clear()
}

/// Owns the note lifecycle: create, edit, soft delete, purge, search and migration.
/// Bodies are AES-GCM encrypted with `key` before they reach the database.
@MainActor
final class NoteStore {
    static let trashRetention: TimeInterval = 30 * 86_400

    /// Fixed id so a legacy note imported twice (for example when clearing the old
    /// Keychain item failed) is recognised instead of duplicated.
    private static let legacyNoteID = UUID(uuidString: "00000000-0000-4000-8000-1E6AC7B01E00")!

    /// Held so the container outlives its main context, which does not keep it alive.
    private let container: ModelContainer
    private let context: ModelContext
    private let key: SymmetricKey
    private let now: () -> Date

    init(container: ModelContainer, key: SymmetricKey, now: @escaping () -> Date = Date.init) {
        self.container = container
        context = container.mainContext
        self.key = key
        self.now = now
    }

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        try ModelContainer(for: Note.self, configurations: ModelConfiguration("BarNotes", isStoredInMemoryOnly: inMemory))
    }

    // MARK: Reading

    /// Notes that are not deleted, newest edit first.
    func activeNotes() throws -> [NoteContent] {
        try fetch(#Predicate<Note> { $0.deletedAt == nil })
    }

    /// Notes in "Recently Deleted", most recently deleted first.
    func deletedNotes() throws -> [NoteContent] {
        try fetch(#Predicate<Note> { $0.deletedAt != nil })
            .sorted { ($0.deletedAt ?? .distantPast) > ($1.deletedAt ?? .distantPast) }
    }

    /// Active notes containing `query`, ignoring case. Bodies are decrypted in memory.
    func search(_ query: String) throws -> [NoteContent] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return try activeNotes() }
        return try activeNotes().filter { $0.body.localizedStandardContains(trimmed) }
    }

    // MARK: Writing

    @discardableResult
    func create(body: String = "") throws -> NoteContent {
        let note = Note(id: UUID(), createdAt: now(), encryptedBody: try encrypt(body))
        context.insert(note)
        try context.save()
        return try content(of: note)
    }

    func update(id: UUID, body: String) throws {
        guard let note = try find(id) else { return }
        note.encryptedBody = try encrypt(body)
        note.editedAt = now()
        try context.save()
    }

    /// Moves the note to Recently Deleted, or discards it for good if it is a Blank note.
    func delete(id: UUID) throws {
        guard let note = try find(id) else { return }
        if try content(of: note).isBlank {
            context.delete(note)
        } else {
            note.deletedAt = now()
        }
        try context.save()
    }

    func restore(id: UUID) throws {
        guard let note = try find(id) else { return }
        note.deletedAt = nil
        try context.save()
    }

    /// Permanently removes notes deleted more than 30 days ago.
    func purgeExpired() throws {
        let cutoff = now().addingTimeInterval(-Self.trashRetention)
        // Filtered in memory so the predicate stays a plain nil check.
        for note in try context.fetch(FetchDescriptor<Note>(predicate: #Predicate { $0.deletedAt != nil })) {
            if let deletedAt = note.deletedAt, deletedAt < cutoff { context.delete(note) }
        }
        try context.save()
    }

    /// Removes the note for good if it is a Blank note. Returns whether it did.
    @discardableResult
    func discardIfBlank(id: UUID) throws -> Bool {
        guard let note = try find(id), try content(of: note).isBlank else { return false }
        context.delete(note)
        try context.save()
        return true
    }

    // MARK: Migration

    /// Imports the single note of earlier versions, then clears it. The legacy copy is
    /// only cleared after the import is saved and reads back, so a failure keeps it.
    func migrateLegacyNote(from legacy: some LegacyNoteSource) throws {
        guard let text = legacy.read(), !NoteContent.isBlank(text) else { return }
        if try find(Self.legacyNoteID) == nil {
            let note = Note(id: Self.legacyNoteID, createdAt: now(), encryptedBody: try encrypt(text))
            context.insert(note)
            try context.save()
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
        try context.fetch(FetchDescriptor<Note>(predicate: #Predicate { $0.id == id })).first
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
