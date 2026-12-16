import BarNotesCore
import CryptoKit
import Foundation
import KeychainAccess

/// Production wiring for `NoteStore`: the encryption key and the legacy note both live
/// in the Keychain under the app's existing service.
enum NoteKeychain {
    private static var keychain: Keychain { Keychain(service: "com.dextercode.BarNotes") }
    private static let keyName = "noteEncryptionKey"

    /// The note encryption key, created on first use.
    static func encryptionKey() throws -> SymmetricKey {
        if let data = try keychain.getData(keyName) { return SymmetricKey(data: data) }
        let key = SymmetricKey(size: .bits256)
        try keychain.set(key.withUnsafeBytes { Data($0) }, key: keyName)
        return key
    }

    /// The single note stored by versions before multi-note support.
    struct LegacyNote: LegacyNoteSource {
        func read() -> String? { try? keychain.get("notes") }
        func clear() { try? keychain.remove("notes") }
    }
}
