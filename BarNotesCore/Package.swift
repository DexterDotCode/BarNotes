// swift-tools-version: 6.0

import PackageDescription

/// The app's pure core: Markdown editing and the encrypted note store. It may only use
/// Foundation, CryptoKit, SwiftData and OSLog. SwiftPM cannot make the compiler reject an
/// SDK module such as AppKit, so `CorePurityTests` fails the test run if any source here
/// imports AppKit, SwiftUI, UIKit or Cocoa.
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

/// Same rules as the app targets: the Swift 6 language mode, which turns on complete
/// concurrency checking with data-race errors, and `any` required for existentials.
var sharedSettings: [SwiftSetting] {
    [
        .swiftLanguageMode(.v6),
        .enableUpcomingFeature("ExistentialAny"),
    ]
}
