import Foundation
import JBSave
import JBSim
import JBWorld
import Testing

/// Old saves are never thrown away: every version's golden file must keep loading. Never
/// regenerate one from the code.
struct GoldenSaveTests {
    private func golden(_ name: String) throws -> Data {
        let tests = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()  // JBSaveTests
            .deletingLastPathComponent()  // Tests
        return try Data(contentsOf: tests.appendingPathComponent("Fixtures/\(name)"))
    }

    @Test func theVersionOneSaveLoadsAndRuns() throws {
        let state = try #require(SaveSlot(contents: golden("save_v1.json"), world: builtWorld()).state)
        // Reached and charted worked out from the fixture by `tools/reference_save_migration.py`.
        var expected = gameInProgress()
        expected.reached = Set(v1Reached.map { AirportID($0) })
        expected.charted = Set(v1Charted.map { AirportID($0) })
        #expect(state == expected)
        #expect(Engine.advance(state, by: FlightHours(1)).cash > state.cash)
    }
}
