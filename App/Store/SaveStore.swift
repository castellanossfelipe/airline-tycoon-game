import Foundation

/// Where the save's bytes live (Software Design 7). A local file now; iCloud Documents later.
protocol SaveStore {
    /// Nil only if there is no save. Throws if there is one that cannot be read.
    func read() throws -> Data?
    /// All or nothing: a failure leaves the previous save as it was.
    func write(_ data: Data) throws
}

/// `save.json` in Application Support.
struct FileSaveStore: SaveStore {
    var directory = URL.applicationSupportDirectory

    private var file: URL { directory.appending(path: "save.json") }

    func read() throws -> Data? {
        do {
            return try Data(contentsOf: file)
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
    }

    func write(_ data: Data) throws {
        let files = FileManager.default
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        // Written beside the save, then swapped in, so the save is never half written.
        let temporary = directory.appending(path: "save.json.tmp")
        try data.write(to: temporary)
        if files.fileExists(atPath: file.path) {
            _ = try files.replaceItemAt(file, withItemAt: temporary)
        } else {
            try files.moveItem(at: temporary, to: file)
        }
    }
}
