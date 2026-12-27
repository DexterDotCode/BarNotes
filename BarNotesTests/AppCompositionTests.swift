import AppKit
import Testing
@testable import BarNotes

@MainActor
@Suite struct AppCompositionTests {
    @Test func theSessionShowsAndHidesThePanelWindow() throws {
        let app = try TestApp()
        app.composition.session.toggle()
        #expect(app.windows.panelIsVisible)
        app.composition.session.toggle()
        #expect(!app.windows.panelIsVisible)
    }

    @Test func everyPartSharesOneSession() throws {
        let app = try TestApp()
        #expect(app.composition.environment.session === app.composition.session)
    }

    /// The Settings controller reports to the session, though the session holds it weakly.
    @Test func settingsBecomingKeyOverAPinnedPanelFloatsIt() throws {
        let app = try TestApp()
        app.composition.session.open()
        app.composition.session.isPinned = true
        app.composition.settings.select(.about)
        let window = try #require(NSApp.windows.first { $0.delegate === app.composition.settings })
        app.composition.settings.windowDidBecomeKey(Notification(name: NSWindow.didBecomeKeyNotification))
        #expect(window.level == .floating)
        app.composition.session.isPinned = false
        #expect(window.level == .normal)
    }

    /// The Settings window's content holds the session, so a strong reference back from
    /// the session would keep the whole graph alive.
    @Test func theGraphIsReleasedAfterSettingsWasMade() async throws {
        weak var session: PanelSession?
        weak var settings: SettingsWindowController?
        try autoreleasepool {
            let app = try TestApp()
            app.composition.settings.select(.about)
            session = app.composition.session
            settings = app.composition.settings
            #expect(session != nil && settings != nil)
        }
        for _ in 0..<200 where session != nil || settings != nil { try await Task.sleep(for: .milliseconds(5)) }
        #expect(settings == nil)
        #expect(session == nil)
    }
}
