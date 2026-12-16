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
        /// Whether the Settings window floats above normal windows.
        var settingsFloats = false
    }

    final class Clock {
        var now = Date(timeIntervalSince1970: 1_700_000_000)
        func advance(_ seconds: TimeInterval) { now = now.addingTimeInterval(seconds) }
    }

    let window = FakeWindow()
    let clock = Clock()
    let suiteName = "PanelSessionTests-\(UUID())"
    let store: NoteStore
    let model: NotesModel
    let session: PanelSession

    init() throws {
        store = NoteStore(container: try NoteStore.makeContainer(inMemory: true), key: SymmetricKey(size: .bits256))
        model = NotesModel(store: store, defaults: UserDefaults(suiteName: suiteName)!, saveDelay: .seconds(60))
        model.load()
        let window = window, clock = clock
        session = PanelSession(model: model,
                               showWindow: { window.isVisible = true; window.shows += 1 },
                               hideWindow: { window.isVisible = false },
                               setSettingsFloating: { window.settingsFloats = $0 },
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
        session.settingsBecameKey()
        #expect(window.settingsFloats)
    }

    @Test func settingsStaysNormalOverAnUnpinnedPanel() {
        session.open()
        session.settingsBecameKey()
        #expect(!window.settingsFloats)
    }

    @Test func settingsStaysNormalWhileThePanelIsClosed() {
        session.isPinned = true
        session.settingsBecameKey()
        #expect(!window.settingsFloats)
    }

    @Test func unpinningReturnsSettingsToNormal() {
        session.open()
        session.isPinned = true
        session.settingsBecameKey()
        session.isPinned = false
        #expect(!window.settingsFloats)
    }

    @Test func closingThePinnedPanelReturnsSettingsToNormal() {
        session.open()
        session.isPinned = true
        session.settingsBecameKey()
        session.close()
        #expect(!window.settingsFloats)
    }
}
