// swift-tools-version: 6.0

import PackageDescription

/// The app's pure core: Markdown editing and the encrypted note store. It may only use
/// Foundation, CryptoKit, SwiftData and OSLog, so it never imports AppKit or SwiftUI.
let package = Package(
    name: "BarNotesCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "BarNotesCore", targets: ["BarNotesCore"]),
    ],
    targets: [
        .target(name: "BarNotesCore", swiftSettings: sharedSettings),
        .testTarget(name: "BarNotesCoreTests", dependencies: ["BarNotesCore"], swiftSettings: sharedSettings),
    ]
)

/// Same rules as the app targets: Swift 6 mode (complete strict concurrency) and `any`
/// required for existentials.
var sharedSettings: [SwiftSetting] {
    [
        .swiftLanguageMode(.v6),
        .enableUpcomingFeature("ExistentialAny"),
    ]
}
