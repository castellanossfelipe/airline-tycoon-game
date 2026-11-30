import Foundation
import JBSave
import JBSim
import Testing

/// What the shell may do with `save.json` after trying to load it.
struct SaveSlotTests {
    @Test func noFileStartsANewGameThatMayBeSaved() {
        let slot = SaveSlot(contents: nil)
        #expect(slot == .new(.newGame()))
        #expect(slot.state == .newGame())
        #expect(slot.mayWrite)
    }

    @Test func aGoodSaveIsLoadedAndMayBeSavedOver() throws {
        let slot = SaveSlot(contents: try SaveFile.encode(gameInProgress()))
        #expect(slot == .loaded(gameInProgress()))
        #expect(slot.state == gameInProgress())
        #expect(slot.mayWrite)
    }

    /// A save this build cannot load holds the player's airline: it is never written over, and
    /// reading it leaves the file as it was.
    @Test(arguments: [#"{"schemaVersion": 2}"#, "damaged"])
    func aSaveThatCannotBeLoadedIsNeverWrittenOverOrModified(text: String) throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: file) }
        try Data(text.utf8).write(to: file)

        let slot = SaveSlot(contents: try Data(contentsOf: file))

        #expect(slot.state == nil)
        #expect(!slot.mayWrite)
        #expect(try Data(contentsOf: file) == Data(text.utf8))
    }
}
