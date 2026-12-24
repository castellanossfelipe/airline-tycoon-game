import Foundation
import JBGeo
import JBRules
import JBSave
import JBSim
import JBWorld
import Testing

// Version 1 and 2 saves, migrated to version 3 (issue #58). The expected sets were worked out
// from the fixtures and the built airports by `tools/reference_save_migration.py`, an independent
// Python implementation of Systems Detail 4.5, not from the Swift migration. Never edit them to
// suit the code.

/// Reached is New York and every stop of every route (4.5 item 1).
let v1Reached: Set<String> = ["KLGA", "EGLL"]
let v2Reached: Set<String> = ["KLGA", "EGLL", "CYQX", "EINN"]

/// Reached, plus what the one stock Dakota flies to from there.
// S1.6c: with the diversion fields (Systems Detail 4.3); was 22 cities with curated airports only. The
// eight added (CYHZ, CYYZ, ESSB, KATL, KCLE, KDTW, KMDW, LEMD) are legs that pass the band over land.
let v1Charted: Set<String> = [
    "CYHZ", "CYUL", "CYYZ", "EBBR", "EDDF", "EDDH", "EDDI", "EGLL", "EGPK", "EHAM", "EIDW", "EINN", "EKCH", "EPWA",
    "ESSB", "KATL", "KBOS", "KCLE", "KDCA", "KDTW", "KLGA", "KMDW", "KPHL", "LEMD", "LFPB", "LIML", "LIRA", "LKPR",
    "LOWW", "LSZH",
]

/// Reached, plus what the two Dakotas (stock; long wings and extra tanks) and the two designs (the
/// same long-winged Dakota; a Skymaster with short-field wings, economy engines and ferry tanks) fly to.
let v2Charted: Set<String> = [
    "BGBW", "BGSF", "BIAR", "BIEG", "BIIS", "BIKF", "BIRK", "BIVM", "CYFB", "CYHZ", "CYQX", "CYUL",
    "CYWG", "CYYR", "CYYZ", "DAAG", "EBBR", "EDDF", "EDDH", "EDDI", "EFHK", "EGLL", "EGPK", "EHAM",
    "EIDW", "EINN", "EKCH", "ENFB", "EPWA", "ESSB", "GCLP", "GMMN", "KATL", "KBOS", "KCLE", "KDCA",
    "KDTW", "KHOU", "KLGA", "KMDW", "KMIA", "KMSP", "KPHL", "KSTL", "LEMD", "LFPB", "LIML", "LIRA",
    "LKPR", "LOWW", "LPAZ", "LPPT", "LSZH", "MKJP", "MUHA", "MYNN", "SVMI", "TJSJ", "TTPP", "TXKF",
]

private func builtResource(_ name: String) throws -> Data {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBSaveTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()
    return try Data(contentsOf: root.appendingPathComponent("App/Resources/World/\(name)"))
}

/// The world as the app has it: the built airports, planes and wind, and the diversion fields.
func builtWorld() throws -> World {
    try World(airports: AirportsFile.decode(builtResource("airports.json")),
              planes: PlanesFile.decode(builtResource("planes_era3.json")),
              wind: WindFile.decode(builtResource("wind.bin")),
              diversionFields: DiversionFieldsFile.decode(builtResource("diversion_fields.json")))
}

private func codes(_ ids: Set<AirportID>) -> Set<String> { Set(ids.map(\.code)) }

/// What the app opens: the migrated save, then charted with the world (`SaveSlot`).
private func opened(_ fixture: String) throws -> GameState {
    try #require(SaveSlot(contents: goldenSave(fixture), world: builtWorld()).state)
}

@Test func v2GoldenSaveMigratesToV3AndRuns() throws {
    let state = try opened("save_v2.json")
    #expect(state.schemaVersion == 3)
    #expect(codes(state.reached) == v2Reached)
    #expect(codes(state.charted) == v2Charted)
    #expect(Engine.advance(state, by: FlightHours(1)).cash > state.cash)
    // And a command still goes through on the migrated game.
    let world = try builtWorld()
    #expect(throws: Never.self) {
        try Engine.apply(.saveDesign(Design(name: "Fresh", spec: .startingDakota)), to: state, world: world).get()
    }
}

@Test func v1GoldenSaveMigratesThroughV2ToV3AndRuns() throws {
    let state = try opened("save_v1.json")
    #expect(state.schemaVersion == 3)
    #expect(codes(state.reached) == v1Reached)
    #expect(codes(state.charted) == v1Charted)
    #expect(Engine.advance(state, by: FlightHours(1)).cash > state.cash)
}

@Test func migrationKeepsEveryRouteDesignPlaneAndCash() throws {
    let v2 = try SaveFile.decode(goldenSave("save_v2.json"))
    #expect(v2.cash == Money(51_220.25))
    #expect(v2.simTime == FlightHours(40.5))
    #expect(v2.wallClockSeconds == 1_800_000_000)
    #expect(v2.routes.count == 2)
    #expect(v2.routes[RouteID("route-1")]?.stops == [AirportID("KLGA"), AirportID("EGLL")])
    #expect(v2.routes[RouteID("route-2")]?.stops == [AirportID("CYQX"), AirportID("EINN")])
    #expect(v2.routes[RouteID("route-2")]?.planes == [PlaneID("plane-2")])
    #expect(v2.designs.count == 2)
    #expect(v2.designs[DesignID("design-1")]?.name == "Ocean Dak")
    #expect(v2.designs[DesignID("design-2")]?.name == "Hauler")
    #expect(v2.fleet.count == 2)
    #expect(v2.fleet[PlaneID("plane-2")]?.name == "Shamrock")
    #expect(v2.designCount == 2)
    #expect(v2.planeCount == 2)
    let v1 = try SaveFile.decode(goldenSave("save_v1.json"))
    #expect(v1.cash == Money(100_625.5))
    #expect(v1.routes.count == 1)
    #expect(v1.fleet.count == 1)
    #expect(v1.planeCount == 1)
}

// The migration steps are pure: they see the old save and nothing else, so no airport file can
// break them. Through `SaveFile.decode` they give reached, and charted equal to it.

@Test(arguments: [("save_v1.json", ["KLGA", "EGLL"]), ("save_v2.json", ["KLGA", "EGLL", "CYQX", "EINN"])])
func migratedSaveReachesNewYorkAndEveryRouteStop(fixture: String, stops: [String]) throws {
    let state = try SaveFile.decode(goldenSave(fixture))
    #expect(codes(state.reached) == Set(stops))
    #expect(state.reached.contains(GameState.defaultStart))
}

@Test(arguments: ["save_v1.json", "save_v2.json"])
func theMigrationStepsChartOnlyWhatIsReached(fixture: String) throws {
    let state = try SaveFile.decode(goldenSave(fixture))
    #expect(state.charted == state.reached)
}

@Test(arguments: ["save_v1.json", "save_v2.json"])
func migratedSaveChartsItsWholeReach(fixture: String) throws {
    let world = try builtWorld()
    let state = try opened(fixture)
    // Everything reached is charted, and what the planes and designs fly to from it.
    #expect(state.charted.isSuperset(of: state.reached))
    #expect(state.charted.count > state.reached.count)
    // Charting the opened game again finds nothing more: the slot charted all of it.
    #expect(Engine.charting(state, world: world) == state)
}

@Test func saveFromTheFutureStillRefused() {
    let data = Data(#"{"schemaVersion": 4, "airline": "Later"}"#.utf8)
    #expect(throws: SaveError.newerVersion(found: 4, supported: 3)) { try SaveFile.decode(data) }
}
