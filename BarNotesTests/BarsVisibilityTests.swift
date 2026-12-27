import Foundation
import Testing
@testable import BarNotes

/// The fade rule of the Bars, on a clock that moves only when a test moves it.
@MainActor
@Suite struct BarsVisibilityTests {
    private let clock = FakeClock()
    private let bars: BarsVisibility

    init() {
        bars = BarsVisibility(clock: clock)
    }

    /// Lets waiting tasks run until the condition holds. The limit only stops a broken
    /// rule from hanging the test.
    private func settle(until condition: () -> Bool) async {
        let limit = ContinuousClock.now + .seconds(10)
        while !condition(), ContinuousClock.now < limit { await Task.yield() }
        #expect(condition())
    }

    private func countdownRuns() async { await settle { clock.sleeperCount == 1 } }

    /// Checks that the Bars fade 2.5 seconds from now, and not earlier.
    private func expectFade() async {
        await countdownRuns()
        clock.advance(by: .milliseconds(2400))
        #expect(clock.sleeperCount == 1)
        #expect(bars.isVisible)
        clock.advance(by: .milliseconds(100))
        await settle { !bars.isVisible }
    }

    /// Checks that no countdown runs, so no amount of time can hide the Bars.
    private func expectHeld() async {
        await settle { clock.sleeperCount == 0 }
        clock.advance(by: .seconds(60))
        for _ in 0..<50 { await Task.yield() }
        #expect(clock.sleeperCount == 0)
        #expect(bars.isVisible)
    }

    @Test func openingThePanelShowsTheBarsEachTimeThenTheyFade() async {
        for _ in 0..<2 {
            bars.panelOpened()
            #expect(bars.isVisible)
            await expectFade()
        }
    }

    @Test func activityShowsTheBarsAndRestartsTheCountdown() async {
        bars.activity()
        await countdownRuns()
        clock.advance(by: .seconds(2))
        bars.activity()
        clock.advance(by: .milliseconds(2400))
        // The first wait ended early and must be followed by one for the rest.
        await countdownRuns()
        #expect(bars.isVisible)
        clock.advance(by: .milliseconds(100))
        await settle { !bars.isVisible }
        bars.activity()
        #expect(bars.isVisible)
    }

    enum Hold: CaseIterable {
        case pointer, focus, voiceOver, search, menu

        @MainActor func begin(_ bars: BarsVisibility) {
            switch self {
            case .pointer: bars.pointerMoved(over: .footer)
            case .focus: bars.focusMoved(to: .pin)
            case .voiceOver: bars.voiceOverChanged(isOn: true)
            case .search: bars.searchChanged(isOpen: true)
            case .menu: bars.menuOpened(on: .formatBar)
            }
        }

        @MainActor func end(_ bars: BarsVisibility) {
            switch self {
            case .pointer: bars.pointerLeftPanel()
            case .focus: bars.focusMoved(to: nil)
            case .voiceOver: bars.voiceOverChanged(isOn: false)
            case .search: bars.searchChanged(isOpen: false)
            case .menu: bars.menuClosed()
            }
        }
    }

    @Test(arguments: Hold.allCases) func aHoldKeepsTheBarsAndItsEndRestartsTheCountdown(_ hold: Hold) async {
        bars.panelOpened()
        await countdownRuns()
        clock.advance(by: .seconds(2))
        hold.begin(bars)
        await expectHeld()
        hold.end(bars)
        await expectFade()
    }

    @Test(arguments: Hold.allCases) func aHoldRevealsHiddenBars(_ hold: Hold) async {
        bars.panelOpened()
        await expectFade()
        hold.begin(bars)
        #expect(bars.isVisible)
    }

    /// The hold begins after the wait is over but before the countdown resumes.
    @Test func aHoldThatBeginsAsTheCountdownEndsKeepsTheBars() async {
        bars.activity()
        await countdownRuns()
        clock.advance(by: .milliseconds(2500))
        bars.searchChanged(isOpen: true)
        await expectHeld()
    }

    @Test func theBarsStayUntilTheLastHoldEnds() async {
        bars.searchChanged(isOpen: true)
        bars.pointerMoved(over: .pin)
        bars.searchChanged(isOpen: false)
        await expectHeld()
        bars.pointerMoved(over: nil)
        await expectFade()
    }

    @Test func activityDuringAHoldDoesNotStartACountdown() async {
        bars.voiceOverChanged(isOn: true)
        bars.activity()
        await expectHeld()
    }

    /// The Panel can close under the pointer, which then never reports leaving.
    @Test func reopeningForgetsWhereThePointerWas() async {
        bars.pointerMoved(over: .formatBar)
        bars.panelOpened()
        await expectFade()
    }

    @Test func theOpenMenuNamesItsBar() {
        #expect(bars.openMenu == nil)
        bars.menuOpened(on: .footer)
        #expect(bars.openMenu == .footer)
        bars.menuClosed()
        #expect(bars.openMenu == nil)
    }
}
