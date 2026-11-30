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

public struct Plane: Codable, Equatable, Sendable {
    public var id: PlaneID

    public init(id: PlaneID) {
        self.id = id
    }
}

/// Only what S0.4 needs of the sketch in Software Design 4.
public struct GameState: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var simTime: FlightHours
    public var cash: Money
    public var routes: [RouteID: Route]
    public var fleet: [PlaneID: Plane]
    /// The background timestamp: the wall-clock time, in seconds since 1970, at which `simTime`
    /// was true. The shell reads the clock; the save keeps this, so a force-quit loses no time.
    public var wallClockSeconds: Double?

    public static func newGame() -> GameState {
        let plane = Plane(id: PlaneID("plane-1"))
        return GameState(schemaVersion: currentSchemaVersion, simTime: FlightHours(0),
                         cash: Placeholders.startCash, routes: [:], fleet: [plane.id: plane])
    }
}
