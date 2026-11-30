import JBSim
import JBWorld
import Testing

/// A new game with New York–London flown by the one plane.
func gameWithARoute() throws -> GameState {
    try Engine.apply(.createRoute(stops: [newYork, london], planes: [placeholderPlane]),
                     to: .newGame(), world: testWorld).get().0
}

struct AdvanceTests {
    @Test(arguments: [0.5, 1, 7.25, 720])
    func advanceRaisesCashByThePlaceholderRateTimesTheTime(hours: Double) throws {
        let before = try gameWithARoute()
        let after = Engine.advance(before, by: FlightHours(hours))
        let earned = Placeholders.profitPerFh.dollars * hours
        #expect(abs(after.cash.dollars - before.cash.dollars - earned) < 0.01)
    }

    @Test func advanceEarnsNothingWithoutARoute() {
        let before = GameState.newGame()
        #expect(Engine.advance(before, by: FlightHours(10)).cash == before.cash)
    }

    @Test func twoRoutesStillEarnTheOnePlaceholderRate() throws {
        let one = try gameWithARoute()
        let (two, _) = try Engine.apply(.createRoute(stops: [newYork, gander], planes: []),
                                        to: one, world: testWorld).get()
        #expect(Engine.advance(two, by: FlightHours(3)).cash == Engine.advance(one, by: FlightHours(3)).cash)
    }
}

struct AdvanceClockTests {
    @Test(arguments: [0, 0.001, 1, 43_200.5])
    func advanceMovesSimTimeByExactlyDt(hours: Double) {
        var before = GameState.newGame()
        before.simTime = FlightHours(12)
        #expect(Engine.advance(before, by: FlightHours(hours)).simTime == FlightHours(12 + hours))
    }
}
