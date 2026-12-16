import Foundation
import SwiftData

/// Persisted form of a note. The body is only ever stored encrypted; use
/// `NoteStore` to read or write it.
@Model
final class Note {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var editedAt: Date
    var deletedAt: Date?
    var encryptedBody: Data

    init(id: UUID, createdAt: Date, encryptedBody: Data) {
        self.id = id
        self.createdAt = createdAt
        self.editedAt = createdAt
        self.deletedAt = nil
        self.encryptedBody = encryptedBody
    }
}

/// A decrypted note as the rest of the app sees it.
struct NoteContent: Identifiable, Equatable, Sendable {
    let id: UUID
    var body: String
    var createdAt: Date
    var editedAt: Date
    var deletedAt: Date?

    /// A Blank note: no visible text. It is discarded instead of kept or deleted.
    var isBlank: Bool { Self.isBlank(body) }

    /// The Blank note rule for any note text, such as the legacy note before import.
    static func isBlank(_ body: String) -> Bool {
        body.allSatisfy(\.isWhitespace)
    }

    /// First non-blank line, without Markdown markers.
    var title: String {
        guard let line = lines.first else { return "New Note" }
        return MarkdownLine(line).content.trimmingCharacters(in: .whitespaces).nonEmpty ?? line
    }

    /// Words in the body, not counting block markers such as `#`, `-` or `- [ ]`.
    var wordCount: Int {
        body.split(whereSeparator: \.isNewline).reduce(0) { count, line in
            count + MarkdownLine(String(line)).content.split(whereSeparator: \.isWhitespace).count
        }
    }

    /// "1 word", "2 words": the footer's word count, inflected for the number.
    static func wordCountLabel(_ count: Int) -> String {
        String(AttributedString(localized: "^[\(count) word](inflect: true)").characters)
    }

    /// The text after the title, on one line.
    var snippet: String {
        lines.dropFirst().joined(separator: " ")
    }

    private var lines: [String] {
        body.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
}

private extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}
