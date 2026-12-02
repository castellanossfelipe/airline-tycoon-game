import Foundation
import JBSave
import Testing

// Software Design 7: the last 3 versions are kept as backups. The plan is a pure function, file
// names in and steps out; the shell's `FileSaveStore` only carries the steps out.

private let save = "save.json"
private func backup(_ number: Int) -> String { "save.backup-\(number).json" }

@Test func backupRotationShiftsOneTwoThreeAndDropsTheFourth() {
    let plan = SaveBackups.plan(existing: [save, backup(1), backup(2), backup(3)],
                                firstWriteSinceLaunch: true, replacedVersion: 3, newVersion: 3)
    // The oldest copy goes first, so nothing is written over; then each moves up one; then the
    // file being replaced becomes the first backup.
    #expect(plan == [.remove(backup(3)), .move(from: backup(2), to: backup(3)),
                     .move(from: backup(1), to: backup(2)), .copy(from: save, to: backup(1))])
}

@Test func backupRotationWithNoBackupsMakesTheFirst() {
    let plan = SaveBackups.plan(existing: [save], firstWriteSinceLaunch: true, replacedVersion: 3,
                                newVersion: 3)
    #expect(plan == [.copy(from: save, to: backup(1))])
}

@Test func backupRotationKeepsGapsAsTheyAre() {
    // Only the second backup exists: it becomes the third, and the first is made.
    let plan = SaveBackups.plan(existing: [save, backup(2)], firstWriteSinceLaunch: true,
                                replacedVersion: 3, newVersion: 3)
    #expect(plan == [.move(from: backup(2), to: backup(3)), .copy(from: save, to: backup(1))])
}

@Test func nothingIsBackedUpWhenThereIsNoSaveToReplace() {
    #expect(SaveBackups.plan(existing: [backup(1)], firstWriteSinceLaunch: true, replacedVersion: nil,
                             newVersion: 3).isEmpty)
    #expect(SaveBackups.plan(existing: [], firstWriteSinceLaunch: true, replacedVersion: nil,
                             newVersion: 3).isEmpty)
}

@Test func noBackupIsMadeOnAnOrdinaryWriteAfterTheFirst() {
    // Or all three copies would be a few seconds old.
    let plan = SaveBackups.plan(existing: [save, backup(1)], firstWriteSinceLaunch: false,
                                replacedVersion: 3, newVersion: 3)
    #expect(plan.isEmpty)
}

private func before(_ version: Int) -> String { "save.before-v\(version).json" }

// The rule changed on 2 Dec 2026: a write that changes `schemaVersion` keeps the old file for good
// as `save.before-v<old>.json`. The rotating copies are for the first write after launch only.

@Test func migrationBackupIsCopiedWhenSchemaVersionChanges() {
    let plan = SaveBackups.plan(existing: [save], firstWriteSinceLaunch: false, replacedVersion: 2,
                                newVersion: 3)
    #expect(plan == [.copy(from: save, to: before(2))])
}

@Test(arguments: [(1, 2), (3, 4), (2, 3)])
func migrationBackupIsNamedAfterTheReplacedVersion(old: Int, new: Int) {
    let plan = SaveBackups.plan(existing: [save], firstWriteSinceLaunch: false, replacedVersion: old,
                                newVersion: new)
    #expect(plan == [.copy(from: save, to: before(old))])
}

@Test func migrationBackupIsNotOverwrittenIfItAlreadyExists() {
    let plan = SaveBackups.plan(existing: [save, before(2)], firstWriteSinceLaunch: false,
                                replacedVersion: 2, newVersion: 3)
    #expect(plan.isEmpty)
}

@Test func migrationBackupIsNotRemovedByLaterRotations() {
    let existing: Set = [save, before(2), backup(1), backup(2), backup(3)]
    let plan = SaveBackups.plan(existing: existing, firstWriteSinceLaunch: true, replacedVersion: 3,
                                newVersion: 3)
    #expect(plan == [.remove(backup(3)), .move(from: backup(2), to: backup(3)),
                     .move(from: backup(1), to: backup(2)), .copy(from: save, to: backup(1))])
}

@Test func migrationBackupIsNeverTheTargetOfRemoveOrMove() {
    let names = [save, before(1), before(2), backup(1), backup(2), backup(3)]
    for launch in [true, false] {
        for (old, new) in [(2, 3), (3, 3)] {
            let plan = SaveBackups.plan(existing: Set(names), firstWriteSinceLaunch: launch,
                                        replacedVersion: old, newVersion: new)
            for step in plan {
                switch step {
                case let .remove(name): #expect(!name.hasPrefix("save.before-v"))
                case let .move(from, to): #expect(!from.hasPrefix("save.before-v") && !to.hasPrefix("save.before-v"))
                case .copy: break
                }
            }
        }
    }
}

@Test func versionChangeAfterLaunchDoesNotRotate() {
    let plan = SaveBackups.plan(existing: [save, backup(1), backup(2)], firstWriteSinceLaunch: false,
                                replacedVersion: 2, newVersion: 3)
    #expect(plan == [.copy(from: save, to: before(2))])
}

@Test func versionChangeOnFirstWriteAfterLaunchKeepsTheMigrationCopyAndRotates() {
    let plan = SaveBackups.plan(existing: [save, backup(1)], firstWriteSinceLaunch: true,
                                replacedVersion: 2, newVersion: 3)
    #expect(plan == [.copy(from: save, to: before(2)), .move(from: backup(1), to: backup(2)),
                     .copy(from: save, to: backup(1))])
}

@Test func noMigrationBackupWhenVersionIsUnchangedOrThereIsNothingToReplace() {
    #expect(SaveBackups.plan(existing: [save], firstWriteSinceLaunch: false, replacedVersion: 3,
                             newVersion: 3).isEmpty)
    #expect(SaveBackups.plan(existing: [], firstWriteSinceLaunch: true, replacedVersion: nil,
                             newVersion: 3).isEmpty)
}

@Test func theVersionOfASaveFileIsReadWithoutDecodingIt() {
    #expect(SaveFile.schemaVersion(of: Data(#"{"schemaVersion": 2, "junk": []}"#.utf8)) == 2)
    #expect(SaveFile.schemaVersion(of: Data("not a save".utf8)) == nil)
}
