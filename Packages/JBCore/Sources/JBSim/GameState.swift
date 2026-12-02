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
    public static let currentSchemaVersion = 3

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

    public init(schemaVersion: Int, simTime: FlightHours, cash: Money, routes: [RouteID: Route],
                designs: [DesignID: Design], fleet: [PlaneID: Plane], wallClockSeconds: Double? = nil,
                designCount: Int, planeCount: Int, reached: Set<AirportID>, charted: Set<AirportID>) {
        self.schemaVersion = schemaVersion
        self.simTime = simTime
        self.cash = cash
        self.routes = routes
        self.designs = designs
        self.fleet = fleet
        self.wallClockSeconds = wallClockSeconds
        self.designCount = designCount
        self.planeCount = planeCount
        self.reached = reached
        self.charted = charted
    }

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, simTime, cash, routes, designs, fleet, wallClockSeconds, designCount, planeCount
        case reached, charted
    }

    /// The sets are read from, and written as, arrays sorted by code: a `Set` has no stable order,
    /// and the same state must give the same bytes (Software Design 7).
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
        simTime = try c.decode(FlightHours.self, forKey: .simTime)
        cash = try c.decode(Money.self, forKey: .cash)
        routes = try c.decode([RouteID: Route].self, forKey: .routes)
        designs = try c.decode([DesignID: Design].self, forKey: .designs)
        fleet = try c.decode([PlaneID: Plane].self, forKey: .fleet)
        wallClockSeconds = try c.decodeIfPresent(Double.self, forKey: .wallClockSeconds)
        designCount = try c.decode(Int.self, forKey: .designCount)
        planeCount = try c.decode(Int.self, forKey: .planeCount)
        reached = Set(try c.decode([AirportID].self, forKey: .reached))
        charted = Set(try c.decode([AirportID].self, forKey: .charted))
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(schemaVersion, forKey: .schemaVersion)
        try c.encode(simTime, forKey: .simTime)
        try c.encode(cash, forKey: .cash)
        try c.encode(routes, forKey: .routes)
        try c.encode(designs, forKey: .designs)
        try c.encode(fleet, forKey: .fleet)
        try c.encodeIfPresent(wallClockSeconds, forKey: .wallClockSeconds)
        try c.encode(designCount, forKey: .designCount)
        try c.encode(planeCount, forKey: .planeCount)
        try c.encode(reached.sorted { $0.code < $1.code }, forKey: .reached)
        try c.encode(charted.sorted { $0.code < $1.code }, forKey: .charted)
    }

    public static func newGame(start: AirportID = defaultStart) -> GameState {
        let plane = Plane(id: PlaneID("plane-1"), name: "", spec: .startingDakota)
        return GameState(schemaVersion: currentSchemaVersion, simTime: FlightHours(0),
                         cash: Placeholders.startCash, routes: [:], designs: [:], fleet: [plane.id: plane],
                         designCount: 0, planeCount: 1, reached: [start], charted: [start])
    }
}
