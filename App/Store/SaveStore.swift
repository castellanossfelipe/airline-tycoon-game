import Foundation
import JBSave
import JBSim

/// Where the save's bytes live (Software Design 7). A local file now; iCloud Documents later.
protocol SaveStore {
    /// Nil only if there is no save. Throws if there is one that cannot be read.
    func read() throws -> Data?
    /// All or nothing: a failure leaves the previous save as it was.
    func write(_ data: Data) throws
}

/// `save.json` in Application Support, with the last three saves kept beside it as
/// `save.backup-1.json` to `-3`, and a write that changes the version keeps the old file for good as
/// `save.before-v<old>.json` (Software Design 7). Which copies to make is `SaveBackups.plan`'s,
/// in JBSave, where it is tested; this only carries the steps out.
final class FileSaveStore: SaveStore {
    private let directory: URL
    /// The rotating backups are taken at the first write after launch.
    private var wroteSinceLaunch = false

    init(directory: URL = URL.applicationSupportDirectory) {
        self.directory = directory
    }

    private var file: URL { directory.appending(path: SaveBackups.saveName) }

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
        backUpBeforeReplacing(with: data)
        wroteSinceLaunch = true
        // Written beside the save, then swapped in, so the save is never half written.
        let temporary = directory.appending(path: "save.json.tmp")
        try data.write(to: temporary)
        if files.fileExists(atPath: file.path) {
            _ = try files.replaceItemAt(file, withItemAt: temporary)
        } else {
            try files.moveItem(at: temporary, to: file)
        }
    }

    /// A backup that cannot be made never stops the save itself from being written.
    private func backUpBeforeReplacing(with data: Data) {
        let files = FileManager.default
        let names = [SaveBackups.saveName] + (1...SaveBackups.kept).map(SaveBackups.backupName)
        let replaced = (try? Data(contentsOf: file)).flatMap(SaveFile.schemaVersion(of:))
        let migrationName = replaced.map(SaveBackups.beforeName)
        let existing = Set((names + [migrationName].compactMap { $0 }).filter { files.fileExists(atPath: directory.appending(path: $0).path) })
        let steps = SaveBackups.plan(
            existing: existing, firstWriteSinceLaunch: !wroteSinceLaunch, replacedVersion: replaced,
            newVersion: SaveFile.schemaVersion(of: data) ?? GameState.currentSchemaVersion)
        // The permanent copy and the rotation do not depend on each other: if one fails the other
        // still runs. Inside the rotation a failure stops it, so nothing is moved over a copy.
        let migration = steps.filter { isMigrationCopy($0) }
        let rotation = steps.filter { !isMigrationCopy($0) }
        for step in migration { _ = carryOut(step, with: files) }
        for step in rotation where !carryOut(step, with: files) { break }
    }

    private func isMigrationCopy(_ step: BackupStep) -> Bool {
        if case let .copy(_, to) = step { return SaveBackups.isMigrationBackup(to) }
        return false
    }

    /// False if the step failed.
    private func carryOut(_ step: BackupStep, with files: FileManager) -> Bool {
        do {
            switch step {
            case let .remove(name): try files.removeItem(at: directory.appending(path: name))
            case let .move(from, to):
                try files.moveItem(at: directory.appending(path: from), to: directory.appending(path: to))
            case let .copy(from, to):
                try files.copyItem(at: directory.appending(path: from), to: directory.appending(path: to))
            }
            return true
        } catch {
            return false
        }
    }
}
