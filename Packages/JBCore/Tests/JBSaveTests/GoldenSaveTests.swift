import Foundation
import JBSave
import JBSim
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
        let state = try SaveFile.decode(golden("save_v1.json"))
        #expect(state == gameInProgress())
        #expect(Engine.advance(state, by: FlightHours(1)).cash > state.cash)
    }
}
