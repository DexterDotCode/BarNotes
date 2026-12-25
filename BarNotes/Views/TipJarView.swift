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
		VStack(spacing: 16) {
			header
			tipList
		}
		.frame(maxWidth: 432)
		.frame(maxWidth: .infinity)
		// Each visit retries a failed load.
		.task { await store.loadProducts() }
		.alert("Thank you!", isPresented: isThankYouShown) {
			Button("OK") { }
		} message: {
			Text("Your tip went through. It means a lot!")
		}
		.alert(isPresented: isErrorShown, error: store.error) { }
	}
	
	private var header: some View {
		VStack(spacing: 6) {
			IconTile(image: Image(systemName: "heart.fill"), color: Color(nsColor: .systemPink), size: 48)
				.padding(.bottom, 4)
			Text("Loving BarNotes so far?")
				.font(.system(size: 20, weight: .semibold))
			Text("I build this app with love. If it made you smile, you can send a sweet little thank you my way.")
				.lineSpacing(2)
				.foregroundStyle(Color.mutedText)
				.fixedSize(horizontal: false, vertical: true)
		}
		.multilineTextAlignment(.center)
		.padding(.horizontal, 16)
	}
	
	@ViewBuilder private var tipList: some View {
		switch store.loadState {
			case .loading:
				ProgressView()
					.padding(.top, 24)
			case .failed:
				VStack(spacing: 10) {
					Text("Couldn't load tips")
						.foregroundStyle(Color.mutedText)
					Button("Try again") {
						Task { await store.loadProducts() }
					}
					.buttonStyle(CapsuleButtonStyle())
				}
				.padding(.top, 24)
			case .loaded:
				SettingsGroup {
					ForEach(store.tips) { tip in
						if tip.id != store.tips.first?.id { SettingsDivider() }
						row(tip)
					}
				}
		}
	}
	
	private func row(_ tip: Tip) -> some View {
		HStack(spacing: 12) {
			tip.tile
			VStack(alignment: .leading, spacing: 1) {
				Text(tip.name)
					.fontWeight(.semibold)
				Text(tip.description)
					.font(.system(size: 12))
					.foregroundStyle(Color.mutedText)
			}
			Spacer(minLength: 0)
			Button {
				Task {
					await store.purchase(tip) { tip in
						try await shop.buy(tip) { try await purchase($0) }
					}
				}
			} label: {
				Text(tip.displayPrice).monospacedDigit().frame(minWidth: 36)
			}
			.buttonStyle(CapsuleButtonStyle())
			.disabled(store.state == .purchasing)
			.accessibilityLabel("Tip \(tip.displayPrice), \(tip.name)")
		}
		.padding(.horizontal, 12)
		.frame(minHeight: 58)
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


private extension Tip {
	/// Each treat has its own picture and colour. A tip added later gets the heart.
	@MainActor var tile: IconTile {
		switch id.split(separator: ".").last.map(String.init) ?? "" {
			case "TinyTreat":
				IconTile(image: Image(.tipTreat), color: Color(nsColor: .systemYellow), glyph: .black.opacity(0.7))
			case "ChocolateCookie":
				IconTile(image: Image(.tipCookie), color: Color(nsColor: .systemBrown))
			case "CupcakeBoost":
				IconTile(image: Image(.tipCupcake), color: Color(nsColor: .systemPink))
			case "SliceOfCake":
				IconTile(image: Image(.tipCake), color: Color(nsColor: .systemPurple))
			case "DessertPlatter":
				IconTile(image: Image(.tipPlatter), color: Color(nsColor: .systemGreen))
			default:
				IconTile(image: Image(systemName: "heart.fill"), color: Color(nsColor: .systemPink))
		}
	}
}
