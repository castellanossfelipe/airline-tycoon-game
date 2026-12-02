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

@Test func backupIsMadeWhenSchemaVersionChanges() {
    // Not the first write since launch, but the write moves the save from version 2 to 3.
    let plan = SaveBackups.plan(existing: [save], firstWriteSinceLaunch: false, replacedVersion: 2,
                                newVersion: 3)
    #expect(plan == [.copy(from: save, to: backup(1))])
}

@Test func theVersionOfASaveFileIsReadWithoutDecodingIt() {
    #expect(SaveFile.schemaVersion(of: Data(#"{"schemaVersion": 2, "junk": []}"#.utf8)) == 2)
    #expect(SaveFile.schemaVersion(of: Data("not a save".utf8)) == nil)
}
