import Foundation
import JBSave
import JBSim
import JBWorld
import Testing

// Software Design 7 and issue #58: the sets are saved as sorted arrays, so the same state always
// gives the same bytes (`Set` order changes from one run to the next).

private let codes = ["KLGA", "CYQX", "EINN", "EGLL", "CYUL", "TXKF", "KPHL", "KBOS", "KDCA", "CYHZ",
                     "BIKF", "EHAM", "LFPB", "LEMD", "LPPT", "KMIA", "KATL", "EDDF", "ENFB", "EKCH"]

private func state(inserting order: [String]) -> GameState {
    var state = GameState.newGame()
    state.reached = Set(order.map { AirportID($0) })
    state.charted = Set(order.reversed().map { AirportID($0) }).union(state.reached)
    return state
}

@Test func setsAreWrittenAsSortedArrays() throws {
    let data = try SaveFile.encode(state(inserting: codes))
    let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    #expect(json["reached"] as? [String] == codes.sorted())
    #expect(json["charted"] as? [String] == codes.sorted())
}

@Test func sameStateGivesSameBytes() throws {
    let first = try SaveFile.encode(state(inserting: codes))
    for shuffle in [codes.reversed(), codes.sorted(), Array(codes.dropFirst(7) + codes.prefix(7))] {
        #expect(try SaveFile.encode(state(inserting: Array(shuffle))) == first)
    }
    #expect(try SaveFile.encode(state(inserting: codes)) == first)
}

@Test func v3SaveRoundTrips() throws {
    var before = state(inserting: codes)
    before.cash = Money(100_000 + 1.0 / 3)
    let loaded = try SaveFile.decode(SaveFile.encode(before))
    #expect(loaded == before)
    #expect(loaded.schemaVersion == 3)
    #expect(loaded.reached == before.reached)
    #expect(loaded.charted == before.charted)
}

@Test(arguments: ["reached", "charted"])
func aV3SaveMissingASetIsRefused(key: String) throws {
    let data = try SaveFile.encode(state(inserting: codes))
    var json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    json[key] = nil
    let damaged = try JSONSerialization.data(withJSONObject: json)
    #expect {
        try SaveFile.decode(damaged)
    } throws: { error in
        if case SaveError.unreadable = error { true } else { false }
    }
    // The slot keeps the file as it is, and never offers to write over it.
    let slot = SaveSlot(contents: damaged)
    #expect(slot.state == nil)
    #expect(!slot.mayWrite)
}
