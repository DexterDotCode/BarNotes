//
//  TipStore.swift
//  BarNotes
//
//  Created by Tanish Mittal on 23/07/25.
//

import Foundation
import OSLog

/// A tip on offer, as the Tip Jar shows it.
struct Tip: Identifiable, Equatable, Sendable {
	let id: String
	let name: String
	let description: String
	let displayPrice: String
	/// Only used to order the tips.
	let price: Decimal
}

/// How a purchase or a transaction update ended. Errors are thrown instead.
enum TipOutcome: Sendable {
	case thanked, unverified, pending, cancelled
}

/// Where tips come from. `StoreKitShop` is the live one.
@MainActor
protocol TipShop: AnyObject {
	func products() async throws -> [Tip]
	/// Outcomes of transactions that don't come through a purchase.
	func updates() -> AsyncStream<TipOutcome>
}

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

/// Whether the tips have been fetched. Kept apart from `TipJarState`, so a failed
/// load never hides the result of a purchase.
enum TipLoadState: Equatable {
	case loading, loaded, failed
}


/// The Tip Jar's state. It does nothing until `start()` or `loadProducts()` is called.
@MainActor @Observable final class TipsStore {
	private(set) var tips = [Tip]()
	private(set) var state = TipJarState.idle
	private(set) var loadState = TipLoadState.loading
	
	@ObservationIgnored private let shop: any TipShop
	@ObservationIgnored private var listener: Task<Void, Never>?
	@ObservationIgnored private var isLoading = false
	
	var error: TipsError? {
		if case .failed(let err) = state { return err }
		return nil
	}
	
	init(shop: any TipShop) {
		self.shop = shop
	}
	
	/// Begins listening for transactions that don't come through `purchase`.
	func start() {
		guard listener == nil else { return }
		let updates = shop.updates()
		listener = Task { [weak self] in
			for await outcome in updates {
				self?.apply(outcome)
			}
		}
	}
	
	/// Fetches the tips unless they are already here. Call again to retry a failure.
	func loadProducts() async {
		guard loadState != .loaded, !isLoading else { return }
		isLoading = true
		defer { isLoading = false }
		loadState = .loading
		do {
			tips = try await shop.products().sorted { $0.price < $1.price }
			// StoreKit returns no products, without an error, when it can't find any.
			loadState = tips.isEmpty ? .failed : .loaded
		} catch {
			Logger.storeKit.error("Loading tip products failed: \(error.localizedDescription, privacy: .public)")
			loadState = .failed
		}
	}
	
	/// Buys `tip` through `buy`, which the view supplies so StoreKit's payment sheet
	/// attaches to the view's window.
	func purchase(_ tip: Tip, using buy: (Tip) async throws -> TipOutcome) async {
		state = .purchasing
		do {
			apply(try await buy(tip))
		} catch {
			Logger.storeKit.error("Purchase failed: \(error.localizedDescription, privacy: .public)")
			state = .failed(.system(error))
		}
	}
	
	/// Returns to idle once the user has seen the thank-you or the error, so they can tip again.
	func reset() {
		state = .idle
	}
	
	private func apply(_ outcome: TipOutcome) {
		switch outcome {
			case .thanked: state = .thanked
			case .unverified: state = .failed(.failedVerification)
			case .pending, .cancelled: state = .idle
		}
	}
}
