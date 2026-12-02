import JBSim
import Testing

struct WallClockValueTests {
    private let now = 1_800_000_000.0

    /// A mark that is not a number could never be saved.
    @Test(arguments: [Double.nan, .infinity, -.infinity])
    func aWallClockThatIsNotANumberIsNeverNoted(bad: Double) throws {
        let fresh = try gameWithARoute()
        #expect(Engine.catchUp(fresh, toWallSeconds: bad) == fresh)
        let marked = Engine.catchUp(fresh, toWallSeconds: now)
        #expect(Engine.catchUp(marked, toWallSeconds: bad) == marked)
    }
}
