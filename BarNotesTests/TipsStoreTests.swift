import Foundation
import Testing
@testable import BarNotes

@MainActor
@Suite struct TipsStoreTests {
    final class FakeShop: TipShop {
        struct Offline: Error {}
        var catalog: [Tip] = []
        var fails = false
        private(set) var loads = 0
        private(set) var subscriptions = 0
        private var continuation: AsyncStream<TipOutcome>.Continuation?

        func products() async throws -> [Tip] {
            loads += 1
            if fails { throw Offline() }
            return catalog
        }

        func updates() -> AsyncStream<TipOutcome> {
            subscriptions += 1
            return AsyncStream { continuation = $0 }
        }

        func send(_ outcome: TipOutcome) { continuation?.yield(outcome) }
    }

    struct Declined: LocalizedError {
        var errorDescription: String? { "Declined" }
    }

    let shop = FakeShop()
    let store: TipsStore

    init() {
        store = TipsStore(shop: shop)
    }

    static func tip(_ id: String, price: Decimal) -> Tip {
        Tip(id: id, name: id, description: "", displayPrice: "$\(price)", price: price)
    }

    let small = tip("small", price: 1)

    @Test func initStartsNothing() async {
        await Task.yield()
        #expect(shop.loads == 0)
        #expect(shop.subscriptions == 0)
        #expect(store.state == .idle)
    }

    @Test(arguments: [
        (TipOutcome.thanked, TipJarState.thanked),
        (.unverified, .failed(.failedVerification)),
        (.pending, .idle),
        (.cancelled, .idle),
    ])
    func purchaseEndsInTheStateForItsOutcome(outcome: TipOutcome, state: TipJarState) async {
        await store.purchase(small) { _ in outcome }
        #expect(store.state == state)
    }

    @Test func aThrownErrorFailsThePurchase() async {
        await store.purchase(small) { _ in throw Declined() }
        #expect(store.state == .failed(.system(Declined())))
        #expect(store.error?.errorDescription == "Declined")
    }

    @Test func theStoreIsPurchasingDuringABuy() async {
        var during: TipJarState?
        await store.purchase(small) { _ in
            during = store.state
            return .thanked
        }
        #expect(during == .purchasing)
    }

    @Test(arguments: [TipOutcome.thanked, .unverified])
    func resetReturnsToIdle(outcome: TipOutcome) async {
        await store.purchase(small) { _ in outcome }
        store.reset()
        #expect(store.state == .idle)
    }

    @Test(arguments: [
        (TipOutcome.thanked, TipJarState.thanked),
        (.unverified, .failed(.failedVerification)),
    ])
    func anUpdateReachesTheSameState(outcome: TipOutcome, state: TipJarState) async throws {
        store.start()
        for _ in 0..<200 where shop.subscriptions == 0 { try await Task.sleep(for: .milliseconds(5)) }
        shop.send(outcome)
        for _ in 0..<200 where store.state != state { try await Task.sleep(for: .milliseconds(5)) }
        #expect(store.state == state)
    }

    @Test func tipsAreListedCheapestFirst() async {
        shop.catalog = [Self.tip("large", price: 10), small, Self.tip("medium", price: 5)]
        await store.loadProducts()
        #expect(store.tips.map(\.id) == ["small", "medium", "large"])
        #expect(store.loadState == .loaded)
    }

    @Test func aFailedLoadCanBeRetried() async {
        shop.fails = true
        await store.loadProducts()
        #expect(store.loadState == .failed)

        shop.fails = false
        shop.catalog = [small]
        await store.loadProducts()
        #expect(store.loadState == .loaded)
        #expect(store.tips == [small])
    }

    @Test func anEmptyCatalogCountsAsAFailedLoad() async {
        await store.loadProducts()
        #expect(store.loadState == .failed)
    }

    @Test func loadedTipsAreNotFetchedAgain() async {
        shop.catalog = [small]
        await store.loadProducts()
        await store.loadProducts()
        #expect(shop.loads == 1)
    }

    @Test func aFailedLoadLeavesThePurchaseStateAlone() async {
        await store.purchase(small) { _ in .thanked }
        shop.fails = true
        await store.loadProducts()
        #expect(store.state == .thanked)
    }
}
