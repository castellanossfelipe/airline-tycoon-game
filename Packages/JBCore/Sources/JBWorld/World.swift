import JBGeo

/// The immutable world data, loaded once at launch.
public struct World: Codable, Equatable, Sendable {
    private var airports: [AirportID: Airport]
    public let planes: PlaneCatalog
    public let wind: WindGrid
    /// Landplane fields the player never sees: only the 60-minute band uses them (Systems Detail 4.3).
    /// Empty unless the shell loads `diversion_fields.json`.
    public let diversionFields: [DiversionField]

    public init(airports: [Airport], planes: PlaneCatalog = .empty, wind: WindGrid = .calm,
                diversionFields: [DiversionField] = []) {
        self.airports = Dictionary(airports.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        self.planes = planes
        self.wind = wind
        self.diversionFields = diversionFields
    }

    public func airport(_ id: AirportID) -> Airport? {
        airports[id]
    }

    /// Every airport, by id.
    public var allAirports: [Airport] {
        airports.values.sorted { $0.id.code < $1.id.code }
    }
}
