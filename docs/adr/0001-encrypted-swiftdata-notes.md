# Store notes in SwiftData with encrypted bodies

Status: accepted

BarNotes promises that notes are stored securely. The Keychain only suits one short string, and plain SwiftData writes plaintext SQLite. Notes are stored in SwiftData (id, dates, soft-delete date) with the body kept as AES-GCM encrypted `Data`. The key lives in the Keychain, so it keeps the iCloud Keychain protection described in the README. Storage is local only, with no CloudKit.

The old single Keychain note migrates in as the first note, and the migration is idempotent. Predicates cannot see the encrypted body, so search decrypts and filters in memory, which is fine for a few hundred notes. `#Index` is not used because it needs macOS 15 and the app deploys to macOS 14.

`NoteStore` must hold its `ModelContainer`; letting it deallocate crashed the app at launch.
