import Foundation
import Testing
@testable import BarNotes

@MainActor
@Suite(.timeLimit(.minutes(1))) struct TipsStoreTests {
    final class FakeShop: TipShop {
        struct Offline: Error {}
        var catalog: [Tip] = []
        var fails = false
        /// Runs during a load, before its result.
        var duringLoad: (() async throws -> Void)?
        private(set) var loads = 0
        private(set) var subscriptions = 0
        private var continuation: AsyncStream<TipOutcome>.Continuation?

        func products() async throws -> [Tip] {
            loads += 1
            try await duringLoad?()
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

    @Test func aSecondPurchaseDuringABuyDoesNothing() async {
        var secondBuys = 0
        await store.purchase(small) { _ in
            await store.purchase(small) { _ in
                secondBuys += 1
                return .cancelled
            }
            #expect(store.state == .purchasing)
            return .thanked
        }
        #expect(secondBuys == 0)
        #expect(store.state == .thanked)
    }

    /// An earlier tip can be approved while a payment sheet is open.
    @Test func anUpdateDuringABuyNeitherAllowsASecondBuyNorIsLost() async {
        store.start()
        await waitUntil { shop.subscriptions == 1 }
        var secondBuys = 0
        await store.purchase(small) { _ in
            shop.send(.thanked)
            await waitUntil { store.state == .thanked }
            #expect(store.isPurchasing)
            await store.purchase(small) { _ in
                secondBuys += 1
                return .thanked
            }
            return .cancelled
        }
        #expect(secondBuys == 0)
        #expect(store.state == .thanked)
        #expect(!store.isPurchasing)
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
    func anUpdateReachesTheSameState(outcome: TipOutcome, state: TipJarState) async {
        store.start()
        #expect(shop.subscriptions == 1)
        shop.send(outcome)
        await waitUntil { store.state == state }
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

    @Test func aCancelledLoadIsNotAFailureAndCanRunAgain() async {
        shop.catalog = [small]
        shop.duringLoad = { throw CancellationError() }
        await store.loadProducts()
        #expect(store.loadState == .loading)

        shop.duringLoad = nil
        await store.loadProducts()
        #expect(store.loadState == .loaded)
        #expect(store.tips == [small])
    }

    /// StoreKit may report a cancelled task as an error of its own, or as no products.
    @Test(arguments: [true, false])
    func aLoadWhoseTaskIsCancelledIsNotAFailure(throwsAnError: Bool) async {
        shop.fails = throwsAnError
        let load = await startLoadThatWaitsForCancellation()
        load.cancel()
        await load.value
        #expect(store.loadState == .loading)
    }

    /// Leaving the Tip Jar cancels its load. Coming back before that load has ended must
    /// still load the tips.
    @Test func aCallDuringALoadThatGetsCancelledStillLoads() async {
        shop.fails = true
        let load = await startLoadThatWaitsForCancellation()
        load.cancel()
        await store.loadProducts()
        #expect(shop.loads == 1)

        shop.fails = false
        shop.catalog = []
        shop.duringLoad = { [shop, small] in shop.catalog = [small] }
        await load.value
        await waitUntil { store.loadState == .loaded }
        #expect(store.tips == [small])
        #expect(shop.loads == 2)
    }

    private func startLoadThatWaitsForCancellation() async -> Task<Void, Never> {
        shop.duringLoad = { try? await Task.sleep(for: .seconds(60)) }
        let load = Task { await store.loadProducts() }
        await waitUntil { shop.loads == 1 }
        return load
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
