@testable import BarNotesCore
import CryptoKit
import Foundation
import Testing
@testable import BarNotes

@MainActor
@Suite struct SearchPaneModelTests {
    final class Clock {
        var now = Date(timeIntervalSince1970: 1_700_000_000)
        func tick() { now = now.addingTimeInterval(60) }
    }

    let clock = Clock()
    let store: NoteStore

    /// Two active notes, "apple tart" edited last, and one in Recently Deleted.
    init() throws {
        let clock = clock
        store = NoteStore(container: try NoteStore.makeContainer(inMemory: true),
                          key: SymmetricKey(size: .bits256), now: { clock.now })
        for body in ["apple pie", "apple tart", "old apple"] {
            try store.create(body: body)
            clock.tick()
        }
        let old = try #require(try store.activeNotes().first { $0.body == "old apple" })
        try store.delete(id: old.id)
    }

    @Test func opensOnEveryNoteWithTheFirstHighlighted() {
        let search = SearchPaneModel(store: store)
        #expect(search.query == "")
        #expect(search.filter == .notes)
        #expect(search.results.map(\.body) == ["apple tart", "apple pie"])
        #expect(search.highlightedNote?.body == "apple tart")
    }

    @Test func theQueryAndTheFilterNarrowTheResults() {
        let search = SearchPaneModel(store: store)
        search.query = " PIE "
        #expect(search.results.map(\.body) == ["apple pie"])
        search.query = "apple"
        search.filter = .deleted
        #expect(search.results.map(\.body) == ["old apple"])
    }

    @Test func theHighlightStaysInsideTheResults() {
        let search = SearchPaneModel(store: store)
        search.moveHighlight(-1)
        #expect(search.highlighted == 0)
        search.moveHighlight(5)
        #expect(search.highlighted == 1)
        #expect(search.highlightedNote?.body == "apple pie")
    }

    @Test func changingTheQueryHighlightsTheFirstResultAgain() {
        let search = SearchPaneModel(store: store)
        search.moveHighlight(1)
        search.query = "apple"
        #expect(search.highlighted == 0)
    }

    @Test func noResultsMeansNoHighlightedNote() {
        let search = SearchPaneModel(store: store)
        search.query = "pear"
        search.moveHighlight(1)
        #expect(search.results.isEmpty)
        #expect(search.highlightedNote == nil)
    }

    @Test func newNotesAppearOnlyAfterAReload() throws {
        let search = SearchPaneModel(store: store)
        search.query = "apple"
        try store.create(body: "apple crumble")
        search.query = "crumble"
        #expect(search.results.isEmpty)
        search.reload()
        #expect(search.results.map(\.body) == ["apple crumble"])
    }
}
