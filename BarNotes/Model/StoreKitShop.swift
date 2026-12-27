import Foundation
import OSLog
import StoreKit

/// The App Store behind `TipShop`. It finishes verified transactions itself.
@MainActor @Observable final class StoreKitShop: TipShop {
    enum PurchaseError: LocalizedError {
        case unknownTip

        var errorDescription: String? { "This tip is no longer available" }
    }

    @ObservationIgnored private var loaded: [String: Product] = [:]

    func products() async throws -> [Tip] {
        let products = try await Product.products(for: myTipProducts)
        loaded = Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0) })
        return products.map {
            Tip(id: $0.id, name: $0.displayName, description: $0.description,
                displayPrice: $0.displayPrice, price: $0.price)
        }
    }

    func updates() -> AsyncStream<TipOutcome> {
        let (stream, continuation) = AsyncStream.makeStream(of: TipOutcome.self)
        let listener = Task {
            for await result in Transaction.updates {
                continuation.yield(await outcome(of: result))
            }
        }
        continuation.onTermination = { _ in listener.cancel() }
        return stream
    }

    /// Buys `tip` through `purchase`, SwiftUI's `@Environment(\.purchase)`. That action
    /// knows the window the view lives in, so StoreKit attaches its payment sheet there.
    /// Calling `Product.purchase()` directly leaves StoreKit to guess a window.
    func buy(_ tip: Tip,
             using purchase: (Product) async throws -> Product.PurchaseResult) async throws -> TipOutcome {
        guard let product = loaded[tip.id] else { throw PurchaseError.unknownTip }
        switch try await purchase(product) {
        case .success(let verification):
            return await outcome(of: verification)
        case .pending:
            Logger.storeKit.info("Purchase pending: the user must act on their account first")
            return .pending
        case .userCancelled:
            Logger.storeKit.info("Purchase cancelled by the user")
            return .cancelled
        @unknown default:
            Logger.storeKit.error("Purchase returned an unknown result")
            return .cancelled
        }
    }

    private func outcome(of result: VerificationResult<Transaction>) async -> TipOutcome {
        switch result {
        case .verified(let transaction):
            await transaction.finish()
            return .thanked
        case .unverified(_, let error):
            Logger.storeKit.error("Transaction verification failed: \(error.localizedDescription, privacy: .public)")
            return .unverified
        }
    }
}
