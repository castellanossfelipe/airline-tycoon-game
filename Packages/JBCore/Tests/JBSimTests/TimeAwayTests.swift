import JBSim
import Testing

struct TimeAwayTests {
    private let now = 1_800_000_000.0

    @Test func theFirstCatchUpOnlyNotesTheWallClock() throws {
        let start = try gameWithARoute()
        let state = Engine.catchUp(start, toWallSeconds: now)
        #expect(state.wallClockSeconds == now)
        #expect(state.simTime == start.simTime)
        #expect(state.cash == start.cash)
    }

    /// Systems Detail 1.1: one flight hour is 60 real seconds. No cap, however long the gap.
    @Test(arguments: [1.0, 60, 90, 86_400.0 * 400])
    func theWholeTimeAwayIsFlownAtOneFlightHourAMinute(seconds: Double) throws {
        let left = Engine.catchUp(try gameWithARoute(), toWallSeconds: now)
        let back = Engine.catchUp(left, toWallSeconds: now + seconds)
        var expected = Engine.advance(left, by: FlightHours(seconds / 60))
        expected.wallClockSeconds = now + seconds
        #expect(back == expected)
    }

    @Test func aClockSetBackCostsNothingAndTimeRunsOnFromThere() throws {
        let left = Engine.catchUp(try gameWithARoute(), toWallSeconds: now)
        let earlier = Engine.catchUp(left, toWallSeconds: now - 3_600)
        #expect(earlier.simTime == left.simTime)
        #expect(earlier.cash == left.cash)
        #expect(Engine.catchUp(earlier, toWallSeconds: now - 3_540).simTime.value == left.simTime.value + 1)
    }
}
