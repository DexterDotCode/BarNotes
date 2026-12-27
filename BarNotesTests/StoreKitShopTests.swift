import StoreKit
import Testing
@testable import BarNotes

/// Only what needs no App Store: `Product` and `Transaction` values cannot be made in tests.
@MainActor
@Suite struct StoreKitShopTests {
    @Test func aTipThatWasNeverLoadedCannotBeBought() async {
        var purchases = 0
        await #expect(throws: StoreKitShop.PurchaseError.unknownTip) {
            try await StoreKitShop().buy(TipsStoreTests.tip("gone", price: 1)) { _ in
                purchases += 1
                return .userCancelled
            }
        }
        #expect(purchases == 0)
    }
}
