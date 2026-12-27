@testable import BarNotesCore
import CryptoKit
import Foundation
import Testing
@testable import BarNotes

@MainActor
@Suite final class PanelSessionTests {
    /// Stands in for the window: records what the session asked it to do.
    final class FakeWindow {
        var isVisible = false
        var shows = 0
    }

    /// Stands in for the Settings window.
    final class FakeSettingsWindow: SettingsWindowPort {
        var floats = false
        var onBecameKey: (() -> Void)?
        func setFloating(_ floating: Bool) { floats = floating }
        func becomeKey() { onBecameKey?() }
    }

    final class Clock {
        var now = Date(timeIntervalSince1970: 1_700_000_000)
        func advance(_ seconds: TimeInterval) { now = now.addingTimeInterval(seconds) }
    }

    let window = FakeWindow()
    let settings = FakeSettingsWindow()
    let clock = Clock()
    let suiteName = "PanelSessionTests-\(UUID())"
    let store: NoteStore
    let model: NotesModel
    let session: PanelSession

    init() throws {
        let window = window, clock = clock
        store = NoteStore(container: try NoteStore.makeContainer(inMemory: true), key: SymmetricKey(size: .bits256),
                          now: { clock.now })
        model = NotesModel(store: store, defaults: UserDefaults(suiteName: suiteName)!, saveDelay: .seconds(60))
        model.load()
        session = PanelSession(model: model,
                               settings: settings,
                               showWindow: { window.isVisible = true; window.shows += 1 },
                               hideWindow: { window.isVisible = false },
                               now: { clock.now })
    }

    deinit {
        UserDefaults().removePersistentDomain(forName: suiteName)
    }

    @Test func unpinnedPanelClosesOnFocusLoss() {
        session.open()
        session.focusLost()
        #expect(!session.isOpen)
        #expect(!window.isVisible)
    }

    @Test func pinnedPanelStaysOpenOnFocusLoss() {
        session.open()
        session.isPinned = true
        session.focusLost()
        #expect(session.isOpen)
        #expect(window.isVisible)
    }

    @Test func iconClickRightAfterAFocusLossCloseDoesNotReopen() {
        session.open()
        session.focusLost()
        clock.advance(0.1)
        session.iconClicked()
        #expect(!session.isOpen)
        #expect(window.shows == 1)
    }

    @Test func iconClickAfterTheDebounceOpensAgain() {
        session.open()
        session.focusLost()
        clock.advance(1)
        session.iconClicked()
        #expect(session.isOpen)
        #expect(window.shows == 2)
    }

    @Test func iconClickClosesAnOpenPanel() {
        session.open()
        clock.advance(5)
        session.iconClicked()
        #expect(!session.isOpen)
    }

    @Test func openingStartsUnpinnedOutOfSearchWithTheCursorInTheNote() {
        session.open()
        session.isPinned = true
        model.startSearch()
        session.close()
        let focusBefore = model.focusRequest
        session.open()
        #expect(!session.isPinned)
        #expect(!model.isSearching)
        #expect(model.focusRequest == focusBefore + 1)
    }

    enum ClosePath: CaseIterable { case command, hotkey, icon, focusLoss }

    @Test(arguments: ClosePath.allCases)
    func closingFromSearchDiscardsTheSearchPaneAndReopensOnTheNote(path: ClosePath) throws {
        model.setBody("secret")
        session.open()
        let id = model.currentID
        #expect(session.handle(.command(.search)))
        model.search?.query = "secret"
        #expect(model.search?.results.count == 1)
        weak let search = model.search

        switch path {
        case .command: #expect(session.handle(.command(.close)))
        case .hotkey: session.toggle()
        case .icon: session.iconClicked()
        case .focusLoss: session.focusLost()
        }
        // Released at close, not at the next open.
        #expect(!session.isOpen)
        #expect(search == nil)
        #expect(!model.isSearching)

        session.open()
        #expect(!model.isSearching)
        #expect(model.currentID == id)
        #expect(model.currentBody == "secret")
        model.startSearch()
        #expect(model.search?.query == "")
    }

    @Test func aPinnedPanelKeepsTheSearchPaneOnFocusLoss() {
        session.open()
        session.isPinned = true
        model.startSearch()
        session.focusLost()
        #expect(model.isSearching)
    }

    @Test func closingSavesPendingEdits() throws {
        session.open()
        model.setBody("unsaved")
        session.close()
        #expect(try store.activeNotes().map(\.body) == ["unsaved"])
    }

    @Test func otherWindowsFloatOnlyWhileThePanelIsOpenAndPinned() {
        #expect(!session.floatsOtherWindows)
        session.open()
        #expect(!session.floatsOtherWindows)
        session.isPinned = true
        #expect(session.floatsOtherWindows)
        session.close()
        #expect(!session.floatsOtherWindows)
    }

    @Test func settingsFloatsWhenItBecomesKeyOverAPinnedPanel() {
        session.open()
        session.isPinned = true
        settings.becomeKey()
        #expect(settings.floats)
    }

    @Test func settingsStaysNormalOverAnUnpinnedPanel() {
        session.open()
        settings.becomeKey()
        #expect(!settings.floats)
    }

    @Test func settingsStaysNormalWhileThePanelIsClosed() {
        session.isPinned = true
        settings.becomeKey()
        #expect(!settings.floats)
    }

    @Test func unpinningReturnsSettingsToNormal() {
        session.open()
        session.isPinned = true
        settings.becomeKey()
        session.isPinned = false
        #expect(!settings.floats)
    }

    @Test func closingThePinnedPanelReturnsSettingsToNormal() {
        session.open()
        session.isPinned = true
        settings.becomeKey()
        session.close()
        #expect(!settings.floats)
    }

    // MARK: Saving

    @Test func focusLossSavesPendingEditsEvenWhilePinned() throws {
        session.open()
        session.isPinned = true
        model.setBody("unsaved")
        session.focusLost()
        #expect(try store.activeNotes().map(\.body) == ["unsaved"])
    }

    @Test func deactivationSavesPendingEdits() throws {
        session.open()
        model.setBody("unsaved")
        session.appDeactivated()
        #expect(try store.activeNotes().map(\.body) == ["unsaved"])
    }

    @Test func terminationSavesPendingEdits() throws {
        session.open()
        model.setBody("unsaved")
        session.appWillTerminate()
        #expect(try store.activeNotes().map(\.body) == ["unsaved"])
    }

    // MARK: Input

    @Test func escapeInSearchLeavesSearch() {
        session.open()
        model.startSearch()
        #expect(session.handle(.escape(isComposing: false)))
        #expect(!model.isSearching)
        #expect(session.isOpen)
    }

    @Test func escapeOutOfSearchClosesThePanel() {
        session.open()
        #expect(session.handle(.escape(isComposing: false)))
        #expect(!session.isOpen)
    }

    @Test func escapeWhileComposingIsLeftToTheInputMethod() {
        session.open()
        #expect(!session.handle(.escape(isComposing: true)))
        #expect(session.isOpen)
    }

    @Test func pinCommandTogglesThePin() {
        session.open()
        #expect(session.handle(.command(.pin)))
        #expect(session.isPinned)
        #expect(session.handle(.command(.pin)))
        #expect(!session.isPinned)
    }

    /// Starts on the second of three notes, where every command has a different result.
    @Test(arguments: [
        (Command.newNote, "", "4 / 4", false),
        (.previousNote, "first", "1 / 3", false),
        (.nextNote, "third", "3 / 3", false),
        (.search, "second", "2 / 3", true),
        (.delete, "third", "2 / 2", false),
    ])
    func noteCommandsActOnTheNotes(command: Command, body: String, position: String, isSearching: Bool) {
        model.setBody("first")
        for body in ["second", "third"] {
            clock.advance(60)
            model.newNote()
            model.setBody(body)
        }
        model.previousNote()
        session.open()

        #expect(session.handle(.command(command)))
        #expect(model.currentBody == body)
        #expect(model.positionLabel == position)
        #expect(model.isSearching == isSearching)
        #expect(session.isOpen)
    }

    private func sessionWithoutNotes() -> PanelSession {
        let window = window
        return PanelSession(model: nil, settings: settings,
                            showWindow: { window.isVisible = true },
                            hideWindow: { window.isVisible = false })
    }

    @Test(arguments: [PanelInput.command(.close), .escape(isComposing: false)])
    func closingWorksWhenNotesFailedToOpen(input: PanelInput) {
        let session = sessionWithoutNotes()
        session.open()
        #expect(session.handle(input))
        #expect(!window.isVisible)
    }

    @Test func pinningWorksWhenNotesFailedToOpen() {
        let session = sessionWithoutNotes()
        session.open()
        #expect(session.handle(.command(.pin)))
        #expect(session.isPinned)
    }

    @Test(arguments: [Command.newNote, .previousNote, .nextNote, .search, .delete])
    func noteCommandsPassThroughWhenNotesFailedToOpen(command: Command) {
        let session = sessionWithoutNotes()
        session.open()
        #expect(!session.handle(.command(command)))
    }
}
