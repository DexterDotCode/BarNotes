import SwiftUI

extension View {
	/// Fades the view without changing layout. A hidden view ignores clicks, but keyboard
	/// focus can still move into it and reveal it. SwiftUI takes a view out of the Tab
	/// order at an opacity of 0 (also at 0.001), so a hidden one keeps an opacity too low
	/// to see.
	func barFade(visible: Bool) -> some View {
		opacity(visible ? 1 : 0.01)
			.allowsHitTesting(visible)
			.animation(.easeInOut(duration: 0.25), value: visible)
	}
}
