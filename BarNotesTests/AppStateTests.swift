import ServiceManagement
import Testing
@testable import BarNotes

/// Only reads the login item. Applying a change would edit the user's real Login Items.
@MainActor
@Suite struct AppStateTests {
    @Test(arguments: [true, false])
    func refreshingShowsTheSystemsLoginItemStatus(shownBefore: Bool) {
        let state = AppState()
        state.launchAtLogin = shownBefore
        state.refreshLaunchAtLogin()
        #expect(state.launchAtLogin == (SMAppService.mainApp.status == .enabled))
    }
}
