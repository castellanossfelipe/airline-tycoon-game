import Foundation
import JBSave
import JBSim
import Testing

/// A save from a later build, with a field this one has never heard of and one it needs gone.
private let fromTheFuture = Data(#"{"schemaVersion": 4, "airline": "Later"}"#.utf8)

struct SaveVersionTests {
    @Test func aNewerSchemaVersionFailsWithAClearError() {
        #expect(throws: SaveError.newerVersion(found: 4, supported: 3)) {
            try SaveFile.decode(fromTheFuture)
        }
        let message = SaveError.newerVersion(found: 4, supported: 3).description
        #expect(message.contains("newer"))
        #expect(message.contains("4"))
    }

    /// Even when this build could read every field it knows.
    @Test func aNewerSaveThatStillDecodesIsRefusedToo() throws {
        var state = gameInProgress()
        state.schemaVersion = 7
        let data = try SaveFile.encode(state)
        #expect(throws: SaveError.newerVersion(found: 7, supported: 3)) { try SaveFile.decode(data) }
    }

    @Test(arguments: ["", "not a save", "{}", #"{"schemaVersion": 1}"#, #"{"schemaVersion": 0}"#])
    func aDamagedSaveFailsAsUnreadable(text: String) {
        #expect {
            try SaveFile.decode(Data(text.utf8))
        } throws: { error in
            if case SaveError.unreadable = error { true } else { false }
        }
    }
}
