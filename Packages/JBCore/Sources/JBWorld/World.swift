import JBGeo

/// The immutable world data, loaded once at launch.
public struct World: Codable, Equatable, Sendable {
    private enum CodingKeys: String, CodingKey { case airports, planes, wind, diversionFields }

    private var airports: [AirportID: Airport]
    public let planes: PlaneCatalog
    public let wind: WindGrid
    /// Landplane fields the player never sees: only the 60-minute band uses them (Systems Detail 4.3).
    /// Empty unless the shell loads `diversion_fields.json`.
    public let diversionFields: [DiversionField]
    /// Every place a twin may divert to: the curated airports and the diversion fields, indexed once
    /// when the world is made. The band checks take this, never a rebuilt copy. Not stored.
    public let diversionIndex: DiversionFields

    public init(airports: [Airport], planes: PlaneCatalog = .empty, wind: WindGrid = .calm,
                diversionFields: [DiversionField] = []) {
        self.airports = Dictionary(airports.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        self.planes = planes
        self.wind = wind
        self.diversionFields = diversionFields
        diversionIndex = DiversionFields(places: airports.map(\.place) + diversionFields.map(\.place))
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let airports = try values.decode([AirportID: Airport].self, forKey: .airports)
        self.init(airports: Array(airports.values), planes: try values.decode(PlaneCatalog.self, forKey: .planes),
                  wind: try values.decode(WindGrid.self, forKey: .wind),
                  diversionFields: try values.decode([DiversionField].self, forKey: .diversionFields))
    }

    public static func == (lhs: World, rhs: World) -> Bool {
        lhs.airports == rhs.airports && lhs.planes == rhs.planes && lhs.wind == rhs.wind
            && lhs.diversionFields == rhs.diversionFields
    }

    public func airport(_ id: AirportID) -> Airport? {
        airports[id]
    }

    /// Every airport, by id.
    public var allAirports: [Airport] {
        airports.values.sorted { $0.id.code < $1.id.code }
    }
}
