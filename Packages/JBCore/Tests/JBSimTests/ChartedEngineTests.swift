import JBRules
import JBSim
import JBWorld
import Testing

// Systems Detail 4.5 inside `Engine.apply`, on the built world (the New York start, KLGA).

struct ChartedEngineTests {
    private func charted(_ state: GameState) -> Set<String> {
        Set(state.charted.map(\.code))
    }

    @Test func savingDesignChartsWhatItCanReach() throws {
        let world = try builtWorld()
        let start = GameState.newGame()
        #expect(charted(start) == ["KLGA"])
        let (after, _) = try Engine.apply(.saveDesign(design("Sky", "skymaster")), to: start, world: world).get()
        // A stock Skymaster flies New York to Gander (Systems Detail 17); the fleet's Dakota flies to Montreal.
        #expect(charted(after).contains("CYQX"))
        #expect(charted(after).contains("CYUL"))
        #expect(after.reached == [AirportID("KLGA")])
    }
}
