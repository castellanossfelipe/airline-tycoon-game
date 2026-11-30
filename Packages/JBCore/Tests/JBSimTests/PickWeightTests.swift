import JBSim
import Testing

struct PickWeightTests {
    /// S0.4 knows only "your cities" (1.5) and all others (1.0) of Systems Detail 16.3.
    @Test func citiesOnYourRoutesWeighMoreInAPick() throws {
        let state = try gameWithARoute()
        #expect(state.pickWeight(of: newYork) == 1.5)
        #expect(state.pickWeight(of: london) == 1.5)
        #expect(state.pickWeight(of: gander) == 1.0)
        #expect(GameState.newGame().pickWeight(of: newYork) == 1.0)
    }
}
