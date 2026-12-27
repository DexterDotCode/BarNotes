import Testing
@testable import BarNotes

@MainActor
@Suite(.timeLimit(.minutes(1))) struct WaitUntilTests {
    @Test func aTimeoutIsAnIssueAtTheCallersLine() async {
        let here = #_sourceLocation
        await withKnownIssue {
            await waitUntil(timeout: .milliseconds(10), sourceLocation: here) { false }
        } matching: { $0.sourceLocation == here }
    }

    @Test func itReturnsOnceTheConditionHolds() async {
        var checks = 0
        await waitUntil {
            checks += 1
            return checks == 3
        }
        #expect(checks == 3)
    }
}
