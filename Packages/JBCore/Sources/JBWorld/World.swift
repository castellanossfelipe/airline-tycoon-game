/// The immutable world data, loaded once at launch.
public struct World: Codable, Equatable, Sendable {
    private var airports: [AirportID: Airport]

    public init(airports: [Airport]) {
        self.airports = Dictionary(airports.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    public func airport(_ id: AirportID) -> Airport? {
        airports[id]
    }
}
