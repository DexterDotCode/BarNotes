import AppKit
import SwiftUI

/// The About tab: the app on the left, the person who makes it on the right.
struct AboutView: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.showSettings) private var showSettings

    #if DIRECT_DISTRIBUTION
    private static let source = "GitHub release"
    private static let pitch = "a coffee keeps it going."
    private static let tipNote = "Opens buymeacoffee.com in your browser"
    #else
    private static let source = "App Store"
    private static let pitch = "a small tip keeps it going."
    private static let tipNote = "Tips are paid through the App Store"
    #endif

    var body: some View {
        GeometryReader { space in
            HStack(spacing: 16) {
                appCard.frame(width: (space.size.width - 16) / 2.15)
                makerCard
            }
        }
    }

    private var appCard: some View {
        VStack(spacing: 4) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 96, height: 96)
                .accessibilityHidden(true)
            Text("BarNotes")
                .font(.system(size: 22, weight: .bold))
                .padding(.top, 12)
            Text("Version \(AppVersion.current) · for macOS")
                .monospacedDigit()
                .foregroundStyle(Color.mutedText)
            Text(Self.source)
                .font(.system(size: 11, weight: .medium))
                .padding(.horizontal, 8)
                .frame(height: 20)
                .background(Color.primary.opacity(0.07), in: .capsule)
                .padding(.top, 8)
            HStack(spacing: 6) {
                Circle().fill(.green).frame(width: 7, height: 7).accessibilityHidden(true)
                Text("Free and open source")
            }
            .font(.system(size: 12))
            .foregroundStyle(Color.mutedText)
            .padding(.top, 4)
            Spacer()
            Button("Quit BarNotes", systemImage: "power") { NSApp.terminate(nil) }
                .buttonStyle(CapsuleButtonStyle())
        }
        .padding(.top, 32)
        .padding([.horizontal, .bottom], 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .settingsCard()
    }

    private var makerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            maker
            Text("BarNotes is free, with no ads and no subscription. If it makes your day a little easier, \(Self.pitch)")
                .lineSpacing(3)
                .foregroundStyle(Color.mutedText)
                .fixedSize(horizontal: false, vertical: true)
            tipButton
            VStack(spacing: 8) {
                Button("GitHub", systemImage: "chevron.left.forwardslash.chevron.right") {
                    openURL(URL(string: "https://github.com/dexterdotcode/barnotes")!)
                }
                Button("Leave a review", systemImage: "star") {
                    openURL(URL(string: "https://apps.apple.com/app/id6744329261?action=write-review")!)
                }
            }
            .buttonStyle(CapsuleButtonStyle(fillsWidth: true))
            Spacer()
            Text(Self.tipNote)
                .font(.system(size: 11))
                .foregroundStyle(Color.mutedText)
                .frame(maxWidth: .infinity)
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .settingsCard()
    }

    private var maker: some View {
        HStack(spacing: 12) {
            Text("TM")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color.mutedText)
                .frame(width: 56, height: 56)
                .background(Color.primary.opacity(0.07), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("Made with \(Image(systemName: "heart.fill")) by")
                    .font(.system(size: 11))
                    .accessibilityLabel("Made with love by")
                Text("Tanish Mittal")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.primary)
                Text("thanks for keeping notes with me")
                    .font(.system(size: 12))
            }
            .foregroundStyle(Color.mutedText)
        }
    }

    @ViewBuilder private var tipButton: some View {
        #if DIRECT_DISTRIBUTION
        Button("Buy me a coffee", systemImage: "cup.and.saucer") {
            openURL(URL(string: "https://www.buymeacoffee.com/dextercode")!)
        }
        .buttonStyle(CapsuleButtonStyle(isProminent: true, fillsWidth: true))
        #else
        Button("Open tip jar", systemImage: "heart") { showSettings(.tipJar) }
            .buttonStyle(CapsuleButtonStyle(isProminent: true, fillsWidth: true))
        #endif
    }
}
