import Testing
import Foundation
import JBGeo
import JBRules
import JBSim
import JBWorld

private func builtResource(_ name: String) throws -> Data {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBSimTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()
    return try Data(contentsOf: root.appendingPathComponent("App/Resources/World/\(name)"))
}

/// The world as the app has it: the built airports, planes and wind.
func builtWorld() throws -> World {
    try World(airports: AirportsFile.decode(builtResource("airports.json")), planes: builtPlanes(),
              wind: WindFile.decode(builtResource("wind.bin")),
              diversionFields: DiversionFieldsFile.decode(builtResource("diversion_fields.json")))
}

/// A new game with these planes, plane-1 first, each the stock build of its type.
func game(flying types: [String]) -> GameState {
    var state = GameState.newGame()
    state.fleet = [:]
    for (index, type) in types.enumerated() {
        let id = PlaneID("plane-\(index + 1)")
        state.fleet[id] = Plane(id: id, name: "", spec: PlaneSpec(type: PlaneTypeID(type)))
    }
    state.planeCount = types.count
    return state
}

@Test func builtWorldCarriesTheDiversionFields() throws {
    #expect(try builtWorld().diversionFields.count > 1_000)
}
