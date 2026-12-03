import Testing
@testable import BarNotes

@Suite struct ScaffoldTests {
    @Test func testTargetRuns() {
        #expect(1 + 1 == 2)
    }
}
