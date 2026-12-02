import JBRules
import JBSim
import JBWorld

/// Save migrations, one function for each step `v(n) -> v(n + 1)` (Software Design 7). A save made
/// by any old build goes through every step after its own, so no save is ever left behind.
enum Migrations {
    /// What version 1 held. Its planes were only ids.
    struct VersionOne: Decodable {
        struct OldPlane: Decodable {
            var id: PlaneID
        }

        var simTime: FlightHours
        var cash: Money
        var routes: [RouteID: Route]
        var fleet: [PlaneID: OldPlane]
        var wallClockSeconds: Double?
    }

    /// What version 2 held: version 3 without the sets of reached and charted cities.
    struct VersionTwo: Decodable {
        var simTime: FlightHours
        var cash: Money
        var routes: [RouteID: Route]
        var designs: [DesignID: Design]
        var fleet: [PlaneID: Plane]
        var wallClockSeconds: Double?
        var designCount: Int
        var planeCount: Int
    }

    /// Everything is kept. Each plane was the one there was: a Dakota with standard parts.
    static func v1ToV2(_ old: VersionOne) -> VersionTwo {
        VersionTwo(
            simTime: old.simTime, cash: old.cash, routes: old.routes, designs: [:],
            fleet: Dictionary(uniqueKeysWithValues: old.fleet.map { id, plane in
                (id, Plane(id: plane.id, name: "", spec: .startingDakota))
            }),
            wallClockSeconds: old.wallClockSeconds, designCount: 0, planeCount: old.fleet.count)
    }

    /// Every version 1 and 2 save began at New York, the only start there was: it is reached, and
    /// so is every stop of every route. Charted is those cities plus whatever the fleet and the
    /// saved designs fly to from them (4.5 item 3), which needs the airports and the wind: so the
    /// step takes the world. Given none, only the reached cities are charted, and the first
    /// `Engine.charting` completes it; the set only grows.
    static func v2ToV3(_ old: VersionTwo, world: World? = nil) -> GameState {
        let reached = Set(old.routes.values.flatMap(\.stops)).union([GameState.defaultStart])
        let migrated = GameState(
            schemaVersion: GameState.currentSchemaVersion, simTime: old.simTime, cash: old.cash,
            routes: old.routes, designs: old.designs, fleet: old.fleet,
            wallClockSeconds: old.wallClockSeconds, designCount: old.designCount,
            planeCount: old.planeCount, reached: reached, charted: reached)
        return world.map { Engine.charting(migrated, world: $0) } ?? migrated
    }
}
