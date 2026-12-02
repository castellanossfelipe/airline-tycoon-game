import Foundation
import JBSave
import JBSim
import JBWorld
import Testing

/// A game with something in every field.
func gameInProgress() -> GameState {
    var state = GameState.newGame()
    let route = Route(id: RouteID("route-1"), stops: [AirportID("KLGA"), AirportID("EGLL")],
                      planes: [PlaneID("plane-1")], openedAt: FlightHours(2.5))
    state.routes = [route.id: route]
    state.simTime = FlightHours(15.25)
    state.cash = Money(100_625.5)
    state.wallClockSeconds = 1_800_000_000
    return state
}

struct SaveRoundTripTests {
    @Test func encodeThenDecodeGivesAnEqualStateAtSchemaVersionThree() throws {
        var state = gameInProgress()
        // Numbers with no short decimal form must survive too.
        state.cash = Money(100_000 + 1.0 / 3)
        state.simTime = FlightHours(0.1 + 0.2)
        let loaded = try SaveFile.decode(SaveFile.encode(state))
        #expect(loaded == state)
        #expect(loaded.schemaVersion == 3)
    }
}
