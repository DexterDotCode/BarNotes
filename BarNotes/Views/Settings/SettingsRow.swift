import SwiftUI

/// One settings row: a title, an optional explanation and a trailing control.
struct SettingsRow<Control: View>: View {
    let title: String
    var detail: String?
    var minHeight: CGFloat = 40
    @ViewBuilder var control: Control

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                if let detail {
                    Text(detail).font(.system(size: 11)).foregroundStyle(Color.mutedText)
                }
            }
            Spacer(minLength: 0)
            control
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(minHeight: minHeight)
    }
}
