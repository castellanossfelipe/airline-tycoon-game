import JBSim
import JBWorld
import Testing

/// A new game with New York–London flown by the one plane.
func gameWithARoute() throws -> GameState {
    try Engine.apply(.createRoute(stops: [newYork, london], planes: [placeholderPlane]),
                     to: withALongRangePlane(), world: testWorld).get().0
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

struct SplitAdvanceTests {
    /// Systems Detail 1.3: live play and time away give the same result.
    @Test(arguments: [1.0, 1.0 / 60, 0.1, 0.7])
    func tenStepsEqualOneStepToTheCent(step: Double) throws {
        let start = try gameWithARoute()
        let once = Engine.advance(start, by: FlightHours(10 * step))
        var split = start
        for _ in 0..<10 { split = Engine.advance(split, by: FlightHours(step)) }

        #expect(abs(split.cash.dollars - once.cash.dollars) < 0.01)
        #expect(abs(split.simTime.value - once.simTime.value) < 1e-9)
        // And everything else is identical.
        split.cash = once.cash
        split.simTime = once.simTime
        #expect(split == once)
    }

    @Test func advanceAndApplyGiveTheSameResultEveryTime() throws {
        #expect(try gameWithARoute() == gameWithARoute())
        let start = try gameWithARoute()
        #expect(Engine.advance(start, by: FlightHours(3.3)) == Engine.advance(start, by: FlightHours(3.3)))
    }
}

struct BackwardsTimeTests {
    /// A phone clock set back must cost nothing (no penalty for being away).
    @Test(arguments: [-1.0, -10_000, .nan, .infinity])
    func advanceIgnoresATimeThatIsNotForward(hours: Double) throws {
        let start = try gameWithARoute()
        #expect(Engine.advance(start, by: FlightHours(hours)) == start)
    }
}
