/// One step of keeping the last three saves as backups (Software Design 7).
public enum BackupStep: Equatable, Sendable {
    case remove(String)
    case move(from: String, to: String)
    /// Copy, leaving the original where it is.
    case copy(from: String, to: String)
}

/// Which old saves to keep before `save.json` is replaced. A pure function: file names in, steps
/// out. The shell only carries the steps out, so the rule is tested on Linux.
public enum SaveBackups {
    public static let saveName = "save.json"
    /// How many backups are kept.
    public static let kept = 3

    public static func backupName(_ number: Int) -> String { "save.backup-\(number).json" }

    /// What to do before a write replaces `save.json`.
    ///
    /// The old file is copied to backup 1, and older backups move up one place, the one past the
    /// third being dropped. That happens at the first write after launch, and at any write that
    /// changes `schemaVersion`; not at every write, or all three copies would be seconds old.
    /// `replacedVersion` is the version of the file being replaced, nil if there is none.
    public static func plan(existing: Set<String>, firstWriteSinceLaunch: Bool, replacedVersion: Int?,
                            newVersion: Int) -> [BackupStep] {
        guard existing.contains(saveName), let replacedVersion else { return [] }
        guard firstWriteSinceLaunch || replacedVersion != newVersion else { return [] }
        var steps: [BackupStep] = []
        // From the oldest, so that nothing is written over a copy still to be moved.
        for number in stride(from: kept, through: 1, by: -1) {
            let name = backupName(number)
            guard existing.contains(name) else { continue }
            steps.append(number == kept ? .remove(name) : .move(from: name, to: backupName(number + 1)))
        }
        steps.append(.copy(from: saveName, to: backupName(1)))
        return steps
    }
}
