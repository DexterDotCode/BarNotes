import SwiftUI

struct SettingsSectionTitle: View {
    let title: String

    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .fontWeight(.semibold)
            .padding(.leading, 2)
            .accessibilityAddTraits(.isHeader)
    }
}
