import JBGeo
import JBRules
import JBWorld

/// What one plane can do from one airport (Systems Detail 16.2 table, planning).
public struct PlanningReach: Equatable, Sendable {
    public var inReach: Set<AirportID>
    public var justBeyond: [AirportID: Gap]

    public init(inReach: Set<AirportID>, justBeyond: [AirportID: Gap]) {
        self.inReach = inReach
        self.justBeyond = justBeyond
    }
}

/// What the globe knows about one airport's dot (Systems Detail 16.2 item 1 and table). The shell copies it into
/// the dot input.
public struct DotReach: Equatable, Sendable {
    public var state: ReachState
    public var inReach: Bool
    /// Just beyond for this plane from the selected airport: the accent while planning.
    public var isJustBeyondForPlane: Bool

    public init(state: ReachState, inReach: Bool, isJustBeyondForPlane: Bool) {
        self.state = state
        self.inReach = inReach
        self.isJustBeyondForPlane = isJustBeyondForPlane
    }

    /// Every charted or map-wide just-beyond airport is seen, planning or not; a charted city can also be just
    /// beyond for this plane. A city that is only just beyond for this plane, charted by nobody and not shown
    /// by the map, stays unseen (4.5 item 5). `planning` is nil while browsing.
    public static func of(_ airport: AirportID, charted: Set<AirportID>, mapGaps: [AirportID: Gap],
                          planning: PlanningReach?) -> DotReach {
        let onTheMap = charted.contains(airport) || mapGaps[airport] != nil
        let beyondForPlane = onTheMap && planning?.justBeyond[airport] != nil
        let state: ReachState = if beyondForPlane {
            .justBeyond
        } else if charted.contains(airport) {
            .charted
        } else if mapGaps[airport] != nil {
            .justBeyond
        } else {
            .uncharted
        }
        return DotReach(state: state, inReach: planning?.inReach.contains(airport) ?? false,
                        isJustBeyondForPlane: beyondForPlane)
    }
}

extension Engine {
    /// In reach: an outbound margin of 0 or more from `from` for this plane. Just beyond: -25% to 0, or blocked
    /// only by the band. It is `Charting.compute` with one reached city and one spec and nothing charted
    /// before, so a city the airline has charted can still be just beyond. The airport itself is neither.
    public static func planningReach(from: AirportID, spec: PlaneSpec, world: World) -> PlanningReach {
        let result = Charting.compute(reached: [from], charted: [], specs: [spec], world: world, wind: world.wind)
        return PlanningReach(inReach: result.charted.subtracting([from]), justBeyond: result.justBeyond)
    }
}

public enum GapText {
    /// "+340 km", or nil for the band: the map never puts it into words (Systems Detail 4.3). A gap is
    /// rounded up to the whole km and never reads as nothing, so closing the gap shown always clears it
    /// (the rule of `PlanCard`).
    public static func text(_ gap: Gap) -> String? {
        switch gap {
        case .band: nil
        case let .km(km): "+\(CardFormat.grouped(max(1, (km - 1e-9).rounded(.up)))) km"
        }
    }
}

public struct NamedGap: Equatable, Sendable {
    public var id: AirportID
    public var text: String?
}

public enum JustBeyondNames {
    /// The just-beyond cities in the order to name them: smallest gap first, a band-blocked city counting as 0,
    /// ties by ID. While planning only the first three are offered for a name (16.2 table); browsing offers
    /// all and the label layout's cap decides. Every just-beyond city keeps its ring and dot either way.
    public static func choose(_ gaps: [AirportID: Gap], planning: Bool) -> [NamedGap] {
        func km(_ gap: Gap) -> Double {
            if case let .km(value) = gap { value } else { 0 }
        }
        let ordered = gaps.sorted { a, b in
            km(a.value) != km(b.value) ? km(a.value) < km(b.value) : a.key.code < b.key.code
        }
        return ordered.prefix(planning ? 3 : ordered.count).map { NamedGap(id: $0.key, text: GapText.text($0.value)) }
    }
}

extension GameState {
    /// Systems Detail 16.3 item 1: 1.5 for your cities, cities in reach and just beyond, 1.0 for other charted.
    /// "In reach" is for planning (this plane from the selected airport); browsing passes none.
    public func pickWeight(of airport: AirportID, inReach: Set<AirportID>, justBeyond: Set<AirportID>) -> Double {
        isOnARoute(airport) || inReach.contains(airport) || justBeyond.contains(airport) ? 1.5 : 1.0
    }
}
