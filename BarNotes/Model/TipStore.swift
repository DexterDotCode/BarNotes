//
//  TipStore.swift
//  BarNotes
//
//  Created by Tanish Mittal on 23/07/25.
//

import Foundation
import OSLog
import StoreKit

enum TipsError: LocalizedError, Equatable {
	case failedVerification
	case system(any Error)
	
	var errorDescription: String? {
		switch self {
			case .failedVerification:
				return "User transaction verification failed"
			case .system(let err):
				return err.localizedDescription
		}
	}
	
	static func == (lhs: TipsError, rhs: TipsError) -> Bool {
		switch (lhs, rhs) {
			case (.failedVerification, .failedVerification):
				return true
			case (.system, .system):
				return lhs.localizedDescription == rhs.localizedDescription
			default:
				return false
		}
	}
}


/// Where the Tip Jar is in a purchase. One value, so an error and a thank-you
/// can never be shown together.
enum TipJarState: Equatable {
	case idle
	case purchasing
	case thanked
	case failed(TipsError)
}


@MainActor @Observable final class TipsStore {
	private(set) var items = [Product]()
	private(set) var state = TipJarState.idle
	
	private var transactionListener: Task<Void, Never>?
	
	var error: TipsError? {
		if case .failed(let err) = state { return err }
		return nil
	}
	
	init() {
		transactionListener = configureTransactionListener()
		Task { await retrieveProducts() }
	}
	
	/// Buys `item` through `buy`, which the view supplies from SwiftUI's
	/// `@Environment(\.purchase)`. That action knows the window the view lives in,
	/// so StoreKit attaches its payment sheet to that window. Calling
	/// `Product.purchase()` directly leaves StoreKit to guess a window, and on macOS
	/// it pushes its remote view into the `NSHostingController` view instead.
	func purchase(
		_ item: Product,
		using buy: (Product) async throws -> Product.PurchaseResult
	) async {
		state = .purchasing
		do {
			let result = try await buy(item)
			await handlePurchase(from: result)
		} catch {
			Logger.storeKit.error("Purchase failed: \(error.localizedDescription, privacy: .public)")
			state = .failed(.system(error))
		}
	}
	
	/// Returns to idle once the user has seen the thank-you or the error, so they can tip again.
	func reset() {
		state = .idle
	}
}


private extension TipsStore {
	
	/// Listens for transactions that don't come directly via the purchase function.
	/// A transaction that fails verification is reported and skipped; the listener keeps running.
	func configureTransactionListener() -> Task<Void, Never> {
		Task { [weak self] in
			for await result in Transaction.updates {
				guard let self else { return }
				await self.handleVerified(result)
			}
		}
	}
	
	/// Get all of the products that are on offer
	func retrieveProducts() async {
		do {
			let products = try await Product.products(for: myTipProducts)
			items = products.sorted(by: { $0.price < $1.price })
		} catch {
			Logger.storeKit.error("Loading tip products failed: \(error.localizedDescription, privacy: .public)")
			state = .failed(.system(error))
		}
	}
	
	/// Handle the result when purchasing a product
	func handlePurchase(from result: Product.PurchaseResult) async {
		switch result {
			case .success(let verification):
				await handleVerified(verification)
				
			case .pending:
				Logger.storeKit.info("Purchase pending: the user must act on their account first")
				state = .idle
				
			case .userCancelled:
				Logger.storeKit.info("Purchase cancelled by the user")
				state = .idle
				
			@unknown default:
				Logger.storeKit.error("Purchase returned an unknown result")
				state = .idle
		}
	}
	
	/// Thanks the user for a verified transaction and finishes it, or reports a verification failure.
	func handleVerified(_ result: VerificationResult<Transaction>) async {
		switch result {
			case .verified(let transaction):
				state = .thanked
				await transaction.finish()
			case .unverified(_, let error):
				Logger.storeKit.error("Transaction verification failed: \(error.localizedDescription, privacy: .public)")
				state = .failed(.failedVerification)
		}
	}
}
