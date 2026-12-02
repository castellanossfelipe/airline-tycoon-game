import JBRules
import JBWorld

public struct Route: Codable, Equatable, Sendable {
    public var id: RouteID
    public var stops: [AirportID]
    public var planes: [PlaneID]
    /// When the route's rotation began: its plane was at the first stop then.
    public var openedAt: FlightHours

    public init(id: RouteID, stops: [AirportID], planes: [PlaneID], openedAt: FlightHours) {
        self.id = id
        self.stops = stops
        self.planes = planes
        self.openedAt = openedAt
    }
}

/// A saved design (Systems Detail 3.3): what to build, under the player's name for it.
public struct Design: Codable, Equatable, Sendable {
    public var name: String
    public var spec: PlaneSpec

    public init(name: String, spec: PlaneSpec) {
        self.name = name
        self.spec = spec
    }
}

public struct Plane: Codable, Equatable, Sendable {
    public var id: PlaneID
    /// Empty for the starting plane.
    public var name: String
    /// The design as it was when the plane was built, not a pointer to a saved one.
    public var spec: PlaneSpec

    public init(id: PlaneID, name: String, spec: PlaneSpec) {
        self.id = id
        self.name = name
        self.spec = spec
    }
}

/// Only what has been built of the sketch in Software Design 4.
public struct GameState: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 2

    public var schemaVersion: Int
    public var simTime: FlightHours
    public var cash: Money
    public var routes: [RouteID: Route]
    public var designs: [DesignID: Design]
    public var fleet: [PlaneID: Plane]
    /// The background timestamp: the wall-clock time, in seconds since 1970, at which `simTime`
    /// was true. The shell reads the clock; the save keeps this, so a force-quit loses no time.
    public var wallClockSeconds: Double?
    /// How many designs and planes have ever been numbered, so an id is never used twice.
    public var designCount: Int
    public var planeCount: Int
    /// Where the airline has been: the start, every stop of every route. Only grows (4.5 item 1).
    public var reached: Set<AirportID>
    /// What the map shows: reached cities and everything the reach set flies to from them. Only grows.
    public var charted: Set<AirportID>

    /// The start city the game begins in until there is a start picker (4.5 item 8).
    public static let defaultStart = AirportID("KLGA")

    public static func newGame(start: AirportID = defaultStart) -> GameState {
        let plane = Plane(id: PlaneID("plane-1"), name: "", spec: .startingDakota)
        return GameState(schemaVersion: currentSchemaVersion, simTime: FlightHours(0),
                         cash: Placeholders.startCash, routes: [:], designs: [:], fleet: [plane.id: plane],
                         designCount: 0, planeCount: 1, reached: [start], charted: [start])
    }
}
