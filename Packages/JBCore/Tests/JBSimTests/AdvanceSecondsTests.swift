import JBSim
import Testing

struct AdvanceSecondsTests {
    /// The app advances about once a second while open, and once for the whole time away.
    @Test func sixHundredOneSecondCallsEqualOneCallOfTenFlightHours() throws {
        let start = try gameWithARoute()
        let once = Engine.advance(start, by: FlightHours(10))
        var split = start
        for _ in 0..<600 { split = Engine.advance(split, by: FlightHours(1.0 / 60)) }

        #expect(abs(split.cash.dollars - once.cash.dollars) < 0.01)
        #expect(abs(split.simTime.value - once.simTime.value) < 1e-9)
        // And everything else is identical.
        split.cash = once.cash
        split.simTime = once.simTime
        #expect(split == once)
    }
}
