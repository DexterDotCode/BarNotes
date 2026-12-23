import BarNotesCore
import Foundation
import Observation
import OSLog

/// What the window shows and does: the active note, navigation between notes, search,
/// delete and restore, and debounced saving. It is thin glue over `NoteStore`.
@MainActor
@Observable
final class NotesModel {
    typealias Filter = NoteStore.SearchFilter

    private(set) var notes: [NoteContent] = []
    private(set) var currentID: UUID?
    private(set) var currentBody = ""
    /// The last save failed: the edit is only in memory until a retry succeeds.
    private(set) var isNotSaved = false

    var isSearching = false
    var query = "" { didSet { refreshResults() } }
    var filter: Filter = .notes { didSet { refreshResults() } }
    private(set) var results: [NoteContent] = []
    var highlighted = 0

    /// Bumped to ask the editor to take keyboard focus.
    private(set) var focusRequest = 0

    @ObservationIgnored private let store: NoteStore
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let legacyNotes: (any LegacyNoteSource)?
    @ObservationIgnored private let saveDelay: Duration
    @ObservationIgnored private var pendingSave: Task<Void, Never>?
    @ObservationIgnored private var dirty = false
    /// Notes decrypted when the search pane opened, so typing does not decrypt them again.
    @ObservationIgnored private var searchSession: NoteStore.SearchSession?

    private static let lastViewedKey = "lastViewedNoteID"

    /// - Parameters:
    ///   - legacyNotes: Where the single note of earlier versions lives, imported by
    ///     `performStartupMaintenance()`. Only the live app passes the Keychain here.
    ///   - saveDelay: How long after the last edit the note is saved.
    init(store: NoteStore, defaults: UserDefaults = .standard,
         legacyNotes: (any LegacyNoteSource)? = nil, saveDelay: Duration = .seconds(1)) {
        self.store = store
        self.defaults = defaults
        self.legacyNotes = legacyNotes
        self.saveDelay = saveDelay
    }

    /// Opens the real store: SwiftData container plus the Keychain key. This is the only
    /// place that names the real Keychain legacy note.
    static func live() throws -> NotesModel {
        let store = NoteStore(container: try NoteStore.makeContainer(), key: try NoteKeychain.encryptionKey())
        let model = NotesModel(store: store, legacyNotes: NoteKeychain.LegacyNote())
        model.performStartupMaintenance()
        model.load()
        return model
    }

    // MARK: Derived

    /// The open note, with the text on screen rather than the last saved copy.
    var current: NoteContent? {
        guard var note = notes.first(where: { $0.id == currentID }) else { return nil }
        note.body = currentBody
        return note
    }
    var wordCount: Int { current?.wordCount ?? 0 }

    /// "3 / 12", counting from the oldest note. Editing never changes a note's number.
    var positionLabel: String {
        guard let index = notes.firstIndex(where: { $0.id == currentID }) else { return "" }
        return "\(index + 1) / \(notes.count)"
    }

    // MARK: Loading

    /// Imports the legacy note, if a source was given, and purges expired Recently
    /// Deleted notes. Run once at launch, before `load()`.
    func performStartupMaintenance() {
        do {
            if let legacyNotes { try store.migrateLegacyNote(from: legacyNotes) }
            try store.purgeExpired()
        } catch {
            Logger.dataOperations.error("Startup maintenance failed: \(error.localizedDescription)")
        }
    }

    /// Picks the note to show: the last-viewed note, else the newest by number, else a new note.
    func load() {
        reload()
        let last = defaults.string(forKey: Self.lastViewedKey).flatMap(UUID.init(uuidString:))
        if let id = notes.first(where: { $0.id == last })?.id ?? notes.last?.id {
            show(id)
        } else {
            newNote()
        }
    }

    /// The window opened: back to the editor, with the cursor in the note.
    func panelDidOpen() {
        isSearching = false
        focusRequest += 1
    }

    // MARK: Editing

    func setBody(_ text: String) {
        guard text != currentBody else { return }
        currentBody = text
        dirty = true
        pendingSave?.cancel()
        pendingSave = Task { [weak self, saveDelay] in
            try? await Task.sleep(for: saveDelay)
            guard !Task.isCancelled else { return }
            self?.flush()
        }
    }

    /// Writes any pending edit now. Called on close, on losing focus and before navigating.
    /// Returns false when the save failed: the edit stays pending for the next call, and
    /// the caller must not leave the note.
    @discardableResult
    func flush() -> Bool {
        pendingSave?.cancel()
        pendingSave = nil
        guard dirty, let id = currentID else { return true }
        do {
            guard let saved = try store.update(id: id, body: currentBody),
                  let index = notes.firstIndex(where: { $0.id == id }) else {
                Logger.dataOperations.error("Save failed: the note is gone")
                isNotSaved = true
                return false
            }
            notes[index] = saved
            dirty = false
            isNotSaved = false
            return true
        } catch {
            Logger.dataOperations.error("Save failed: \(error.localizedDescription)")
            isNotSaved = true
            return false
        }
    }

    // MARK: Navigation

    func newNote() {
        guard flush() else { return }
        if let current, current.isBlank {
            leaveSearch()
            return
        }
        do {
            let note = try store.create()
            reload()
            show(note.id)
            leaveSearch()
        } catch {
            Logger.dataOperations.error("Create failed: \(error.localizedDescription)")
        }
    }

    // `notes` is oldest first, so the previous (older) note is earlier in the list.
    func previousNote() { step(-1) }
    func nextNote() { step(1) }

    private func step(_ offset: Int) {
        guard let index = notes.firstIndex(where: { $0.id == currentID }) else { return }
        let target = index + offset
        guard notes.indices.contains(target) else { return }
        open(notes[target].id)
    }

    /// Moves to a note, dropping the current one first if it was left blank.
    func open(_ id: UUID) {
        guard flush() else { return }
        if id != currentID, let current = currentID, (try? store.discardIfBlank(id: current)) == true {
            reload()
        }
        show(id)
        leaveSearch()
    }

    func deleteCurrent() {
        guard !isSearching else { return }
        guard flush(), let id = currentID, let index = notes.firstIndex(where: { $0.id == id }) else { return }
        do {
            try store.delete(id: id)
            reload()
            if notes.isEmpty { currentID = nil; newNote() } else { show(notes[min(index, notes.count - 1)].id) }
        } catch {
            Logger.dataOperations.error("Delete failed: \(error.localizedDescription)")
        }
    }

    // MARK: Search

    func startSearch() {
        guard flush() else { return }
        isSearching = true
        do { searchSession = try store.searchSession() } catch {
            searchSession = nil
            Logger.dataOperations.error("Search failed: \(error.localizedDescription)")
        }
        filter = .notes
        query = ""
        refreshResults()
    }

    func leaveSearch() {
        isSearching = false
        searchSession = nil
        focusRequest += 1
    }

    func moveHighlight(_ offset: Int) {
        guard !results.isEmpty else { return }
        highlighted = min(max(highlighted + offset, 0), results.count - 1)
    }

    /// Opens the highlighted result; a deleted note is restored first.
    func openHighlighted() {
        guard results.indices.contains(highlighted) else { return }
        let note = results[highlighted]
        if note.deletedAt != nil, !restore(note.id) { return }
        open(note.id)
    }

    /// Returns whether the note was restored.
    @discardableResult
    func restore(_ id: UUID) -> Bool {
        do {
            try store.restore(id: id)
            reload()
            if searchSession != nil { searchSession = try? store.searchSession() }
            refreshResults()
            return true
        } catch {
            Logger.dataOperations.error("Restore failed: \(error.localizedDescription)")
            return false
        }
    }

    // MARK: Internals

    private func show(_ id: UUID) {
        currentID = id
        currentBody = notes.first { $0.id == id }?.body ?? ""
        dirty = false
        isNotSaved = false
        defaults.set(id.uuidString, forKey: Self.lastViewedKey)
        focusRequest += 1
    }

    private func reload() {
        notes = (try? store.notesByNumber()) ?? notes
    }

    private func refreshResults() {
        results = searchSession?.search(query, in: filter) ?? []
        highlighted = 0
    }
}
