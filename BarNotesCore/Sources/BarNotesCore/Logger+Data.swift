import OSLog

extension Logger {
    /// Data operations of the note store, under the app's subsystem so log output
    /// reads the same as before the store moved into this package.
    static let dataOperations = Logger(subsystem: "com.dextercode.BarNotes", category: "DataOperations")
}
