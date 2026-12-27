import BarNotesCore
import Foundation
import Observation
import OSLog

/// The state of one open Search pane: the query, the filter, the results, the highlight
/// and the decrypted notes. `NotesModel` holds it only while the pane is open, so
/// releasing it is what removes the decrypted notes from memory.
@MainActor
@Observable
final class SearchPaneModel {
    typealias Filter = NoteStore.SearchFilter

    var query = "" { didSet { refreshResults() } }
    var filter: Filter = .notes { didSet { refreshResults() } }
    private(set) var results: [NoteContent] = []
    var highlighted = 0

    @ObservationIgnored private let store: NoteStore
    /// Notes decrypted when the search pane opened, so typing does not decrypt them again.
    @ObservationIgnored private var session: NoteStore.SearchSession?

    init(store: NoteStore) {
        self.store = store
        reload()
    }

    var highlightedNote: NoteContent? {
        results.indices.contains(highlighted) ? results[highlighted] : nil
    }

    func moveHighlight(_ offset: Int) {
        guard !results.isEmpty else { return }
        highlighted = min(max(highlighted + offset, 0), results.count - 1)
    }

    /// Reads the notes again, after the store changed. If that fails the pane is empty.
    func reload() {
        do { session = try store.searchSession() } catch {
            session = nil
            Logger.dataOperations.error("Search failed: \(error.localizedDescription)")
        }
        refreshResults()
    }

    private func refreshResults() {
        results = session?.search(query, in: filter) ?? []
        highlighted = 0
    }
}
