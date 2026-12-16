import Foundation
import Testing

/// The core package must stay free of UI frameworks. SwiftPM has no setting that makes
/// the compiler reject an import of an SDK module on macOS, so this test reads the
/// package's sources and fails on any such import.
@Suite struct CorePurityTests {
    static let forbiddenModules: Set<String> = ["AppKit", "SwiftUI", "UIKit", "Cocoa"]

    /// `BarNotesCore/Sources/BarNotesCore`, found from this file's place in the package.
    static let sourcesDirectory = URL(filePath: #filePath)
        .deletingLastPathComponent() // BarNotesCoreTests
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent() // BarNotesCore
        .appending(path: "Sources/BarNotesCore")

    /// The module an import line names, for every form Swift accepts:
    /// `import X`, `@testable import X`, `@preconcurrency import X`,
    /// `@_exported import X`, `import struct X.Y` and `import X.Submodule`.
    static func importedModule(in line: String) -> String? {
        let pattern = /^\s*(?:@\w+\s+)*import\s+(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?(\w+)/
        return line.firstMatch(of: pattern).map { String($0.1) }
    }

    @Test(arguments: [
        ("import AppKit", "AppKit"),
        ("  import SwiftUI", "SwiftUI"),
        ("@preconcurrency import AppKit", "AppKit"),
        ("@_exported @preconcurrency import Cocoa", "Cocoa"),
        ("import struct SwiftUI.Color", "SwiftUI"),
        ("import UIKit.UIColor", "UIKit"),
        ("import Foundation", "Foundation"),
    ])
    func importLinesNameTheirModule(line: String, module: String) {
        #expect(Self.importedModule(in: line) == module)
    }

    @Test(arguments: ["// import AppKit", "let important = 1", "/// Never import SwiftUI here."])
    func linesThatAreNotImportsNameNoModule(line: String) {
        #expect(Self.importedModule(in: line) == nil)
    }

    @Test func coreSourcesImportNoUIFramework() throws {
        let files = (FileManager.default.enumerator(at: Self.sourcesDirectory, includingPropertiesForKeys: nil)?
            .allObjects as? [URL] ?? [])
            .filter { $0.pathExtension == "swift" }
        try #require(!files.isEmpty, "No sources found at \(Self.sourcesDirectory.path)")

        for file in files {
            let lines = try String(contentsOf: file, encoding: .utf8).split(separator: "\n", omittingEmptySubsequences: false)
            for (number, line) in lines.enumerated() {
                if let module = Self.importedModule(in: String(line)), Self.forbiddenModules.contains(module) {
                    Issue.record("\(file.lastPathComponent):\(number + 1) imports \(module)")
                }
            }
        }
    }
}
