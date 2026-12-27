import Observation

/// Decides whether the Bars are visible. The views report events, and the Bars show on
/// each one, then fade once nothing has happened for `idleTimeout`. They do not fade while
/// something holds them: the pointer or keyboard focus on a Bar, VoiceOver, the Search
/// pane or an open bar menu. When the last hold ends, the countdown starts again.
@MainActor
@Observable
final class BarsVisibility {
    enum Bar: CaseIterable {
        case formatBar, pin, footer
    }

    static let idleTimeout: Duration = .seconds(2.5)

    private(set) var isVisible = true
    /// The Bar whose menu is open.
    private(set) var openMenu: Bar?

    @ObservationIgnored private var pointerBar: Bar?
    @ObservationIgnored private var focusedBar: Bar?
    @ObservationIgnored private var isVoiceOverOn = false
    @ObservationIgnored private var isSearchOpen = false

    /// Time on the clock since this object was made.
    @ObservationIgnored private let elapsed: () -> Duration
    @ObservationIgnored private let sleep: @Sendable (Duration) async throws -> Void
    @ObservationIgnored private var deadline: Duration = .zero
    @ObservationIgnored private var countdown: Task<Void, Never>?

    init<C: Clock>(clock: C = ContinuousClock()) where C.Duration == Duration {
        let start = clock.now
        elapsed = { start.duration(to: clock.now) }
        sleep = { try await clock.sleep(for: $0) }
    }

    // MARK: Events

    /// The Panel opened. The pointer position from the last time it was open is stale.
    func panelOpened() {
        pointerBar = nil
        activity()
    }

    /// Typing, or a move to another note. Each call only moves the deadline; a single
    /// waiting task runs until the deadline holds.
    func activity() {
        show()
        deadline = elapsed() + Self.idleTimeout
        guard !isHeld, countdown == nil else { return }
        countdown = Task { [weak self, sleep] in
            while let remaining = self?.remaining, remaining > .zero {
                do {
                    try await sleep(remaining)
                    try Task.checkCancellation()
                } catch {
                    return
                }
            }
            self?.fade()
        }
    }

    /// The pointer moved in the Panel, over a Bar or over the note (`nil`).
    func pointerMoved(over bar: Bar?) {
        updateHolds { pointerBar = bar }
        activity()
    }

    func pointerLeftPanel() {
        updateHolds { pointerBar = nil }
    }

    /// Keyboard focus moved into a Bar, or out of all of them (`nil`).
    func focusMoved(to bar: Bar?) {
        updateHolds { focusedBar = bar }
    }

    func voiceOverChanged(isOn: Bool) {
        updateHolds { isVoiceOverOn = isOn }
    }

    func searchChanged(isOpen: Bool) {
        updateHolds { isSearchOpen = isOpen }
    }

    func menuOpened(on bar: Bar) {
        updateHolds { openMenu = bar }
    }

    /// The bar menu closed, with the pointer over a Bar or not (`nil`).
    func menuClosed(pointerOver bar: Bar? = nil) {
        updateHolds {
            openMenu = nil
            pointerBar = bar
        }
    }

    // MARK: Rule

    private var isHeld: Bool {
        pointerBar != nil || focusedBar != nil || isVoiceOverOn || isSearchOpen || openMenu != nil
    }

    private var remaining: Duration { deadline - elapsed() }

    private func updateHolds(_ change: () -> Void) {
        let wasHeld = isHeld
        change()
        guard isHeld != wasHeld else { return }
        if isHeld {
            countdown?.cancel()
            countdown = nil
            show()
        } else {
            activity()
        }
    }

    /// Writes only on a change, so pointer movement does not redraw the views.
    private func show() {
        if !isVisible { isVisible = true }
    }

    private func fade() {
        countdown = nil
        isVisible = false
    }
}
