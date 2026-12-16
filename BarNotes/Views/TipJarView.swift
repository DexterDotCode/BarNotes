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
	@Environment(\.purchase) private var purchase
	
	var body: some View {
		List {
			VStack(spacing: 10) {
				header
				
				ForEach(store.items) { item in
					TipRow(item)
				}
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
	TipJarView()
		.environment(TipsStore())
}


private extension TipJarView {
	
	@ViewBuilder func TipRow(_ item: Product) -> some View {
		HStack {
			VStack(alignment: .leading, spacing: 5) {
				Text(item.displayName)
					.font(.headline)
				Text(item.description)
					.font(.subheadline)
			}
			.fontDesign(.rounded)
			
			Spacer()
			
			Button(item.displayPrice) {
				Task { await store.purchase(item, using: { try await purchase($0) }) }
			}
			.buttonStyle(.bordered)
			.disabled(store.state == .purchasing)
			.font(.callout.bold())
		}
	}
}
