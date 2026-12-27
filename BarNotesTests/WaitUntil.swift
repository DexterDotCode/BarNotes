import Testing

/// Waits for work that finishes on its own time, such as a SwiftUI update or a task.
/// If `condition` still does not hold at the timeout, records an issue at the caller's line.
/// Returns early, without an issue of its own, when the test's time limit cancels it.
@MainActor
func waitUntil(timeout: Duration = .seconds(10), sourceLocation: SourceLocation = #_sourceLocation,
               _ condition: () throws -> Bool) async rethrows {
    let deadline = ContinuousClock.now + timeout
    while try !condition() {
        guard ContinuousClock.now < deadline else {
            Issue.record("Still waiting after \(timeout)", sourceLocation: sourceLocation)
            return
        }
        do { try await Task.sleep(for: .milliseconds(5)) } catch { return }
    }
}
