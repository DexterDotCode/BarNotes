//
//  TipJar.swift
//  BarNotes
//
//  Created by Tanish Mittal on 23/07/25.
//

import StoreKit
import SwiftUI


struct TipJarView: View {
	@Environment(TipsStore.self) var store
	@Environment(StoreKitShop.self) private var shop
	@Environment(\.purchase) private var purchase
	
	var body: some View {
		List {
			VStack(spacing: 10) {
				header
				
				tipList
			}
			.fontDesign(.rounded)
			.multilineTextAlignment(.center)
		}
		.scrollDisabled(true)
		
		.alert("Thank you!", isPresented: isThankYouShown) {
			Button("OK") { }
		} message: {
			Text("Your tip went through. It means a lot!")
		}
		.alert(isPresented: isErrorShown, error: store.error) { }
	}
	
	@ViewBuilder private var tipList: some View {
		switch store.loadState {
			case .loading:
				ProgressView()
			case .failed:
				Text("Couldn't load tips")
					.foregroundStyle(.secondary)
				Button("Try Again") {
					Task { await store.loadProducts() }
				}
			case .loaded:
				ForEach(store.tips) { tip in
					TipRow(tip)
				}
		}
	}
	
	private var header: some View {
		Group {
			Text("Loving the app so far?")
				.font(.title2)
				.bold()
			
			Text("I build this app with love. If it made you smile, you can send a sweet little thank you my way! 🍫")
				.font(.body)
				.padding(.bottom, 16)
		}
	}
	
	/// Shown while the store is thanked. Dismissing it resets the store.
	private var isThankYouShown: Binding<Bool> {
		Binding(
			get: { store.state == .thanked },
			set: { if !$0 { store.reset() } }
		)
	}
	
	/// Shown while the store has an error. Dismissing it resets the store.
	private var isErrorShown: Binding<Bool> {
		Binding(
			get: { store.error != nil },
			set: { if !$0 { store.reset() } }
		)
	}
}


#Preview {
	let shop = StoreKitShop()
	return TipJarView()
		.environment(TipsStore(shop: shop))
		.environment(shop)
}


private extension TipJarView {
	
	@ViewBuilder func TipRow(_ item: Tip) -> some View {
		HStack {
			VStack(alignment: .leading, spacing: 5) {
				Text(item.name)
					.font(.headline)
				Text(item.description)
					.font(.subheadline)
			}
			.fontDesign(.rounded)
			
			Spacer()
			
			Button(item.displayPrice) {
				Task {
					await store.purchase(item) { tip in
						try await shop.buy(tip) { try await purchase($0) }
					}
				}
			}
			.buttonStyle(.bordered)
			.disabled(store.state == .purchasing)
			.font(.callout.bold())
		}
	}
}
