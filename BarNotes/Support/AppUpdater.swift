#if DIRECT_DISTRIBUTION
import Sparkle

/// Sparkle auto update. Only the direct-download target compiles this in; the
/// Mac App Store build updates through the store and must not contain Sparkle.
@MainActor
final class AppUpdater {
    static let shared = AppUpdater()

    private let controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)

    private init() {}

    func checkForUpdates() {
        controller.checkForUpdates(nil)
    }
}
#endif
