import JBRules
import JBWorld

/// The plane the globe is lit for, as the city card shows it before any line is drawn (Systems Detail 16.3
/// item 7, Design Language 7.7): who it is and how far it flies.
public struct PlanningPlane: Equatable, Sendable {
    public var id: PlaneID
    /// Its own name, or its type's while it has none (names for every plane come with S1.6e).
    public var name: String
    public var spec: PlaneSpec
    public var engines: Int
    /// The design's still-air range, before any runway or wind.
    public var rangeKm: Double
    public var rangeText: String
    /// Another idle plane could be taken instead.
    public var canChange: Bool

    /// Nil with no city selected or no idle plane.
    public static func of(_ planning: Planning, in state: GameState, world: World) -> PlanningPlane? {
        guard planning.selected != nil, let id = planning.plane(in: state), let plane = state.fleet[id],
              let type = world.planes.type(plane.spec.type),
              let stats = DesignRules.stats(of: plane.spec, in: world.planes)
        else { return nil }
        let named = Names.trimmed(plane.name)
        return PlanningPlane(id: id, name: named.isEmpty ? type.name : named, spec: plane.spec,
                             engines: type.engines, rangeKm: stats.rangeKm,
                             rangeText: "\(CardFormat.grouped(stats.rangeKm.rounded())) km",
                             canChange: state.idlePlanes.count > 1)
    }
}

extension Planning {
    /// A plane just bought becomes the planning plane (Systems Detail 16.3 item 7).
    public mutating func noticeBought(in events: [Event]) {
        for case let .planeBought(id) in events { choosePlane(id) }
    }
}
