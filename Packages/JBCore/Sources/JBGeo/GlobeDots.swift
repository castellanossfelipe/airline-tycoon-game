import Foundation

/// How an airport stands to the airline's charts (Systems Detail 4.5). The shell maps it from JBSim.
public enum ReachState: Codable, Equatable, Sendable {
    case charted, justBeyond, uncharted
}

public enum DotMode: Codable, Equatable, Sendable {
    case browsing, planning
}

/// A role, not a colour: the theme turns it into one (Design Language 4.2).
public enum DotTone: Codable, Equatable, Sendable {
    case fullInk, accent, quiet
}

public enum DotShape: Codable, Equatable, Sendable {
    /// `brokenRing` is an open ring with a notch: a city blocked only by the 60-minute rule (16.2).
    case solid, openRing, brokenRing
}

/// The broken ring's notch (Systems Detail 16.2 table). At 2.5 to 4 pt a small notch would not read, so
/// it is a quarter of the ring. [tune]
public enum BrokenRing {
    public static let notchDegrees = 90.0
    /// The arc that is drawn, in degrees clockwise from 12 o'clock: the notch is centred there.
    public static let drawnArc = (startDeg: notchDegrees / 2, endDeg: 360 - notchDegrees / 2)
}

public struct DotInput: Equatable, Sendable {
    public var id: String
    public var point: ScreenPoint
    /// The cosine of the angle from the view's centre; 0 or less is the far side, not drawn.
    public var depth: Double
    public var isTown: Bool
    public var population: Double
    public var state: ReachState
    public var isYours: Bool
    public var inReach: Bool
    public var isSelected: Bool
    /// Just beyond for the plane being planned with, from the selected airport (the accent while planning).
    /// A city just beyond across the map but not for this plane has `state == .justBeyond` and this false.
    public var isJustBeyondForPlane: Bool
    /// Just beyond only because of the band: a broken ring, never a gap name.
    public var isBandOnly: Bool
    /// On a route of the selected airport, which is selected with no plane to plan with: full ink while browsing.
    public var isOnSelectedRoute: Bool

    public init(id: String, point: ScreenPoint, depth: Double, isTown: Bool, population: Double, state: ReachState,
                isYours: Bool, inReach: Bool, isSelected: Bool = false, isJustBeyondForPlane: Bool = false,
                isBandOnly: Bool = false, isOnSelectedRoute: Bool = false) {
        self.id = id
        self.point = point
        self.depth = depth
        self.isTown = isTown
        self.population = population
        self.state = state
        self.isYours = isYours
        self.inReach = inReach
        self.isSelected = isSelected
        self.isJustBeyondForPlane = isJustBeyondForPlane
        self.isBandOnly = isBandOnly
        self.isOnSelectedRoute = isOnSelectedRoute
    }
}

/// Light, while planning only: this plane can fly there now, or almost can (Design Language 3.1).
public enum DotLight: Equatable, Sendable {
    case none, reach, beyond
}

public struct DrawnDot: Equatable, Sendable {
    public var id: String
    public var point: ScreenPoint
    public var radius: Double
    public var tone: DotTone
    public var shape: DotShape
    public var light: DotLight = .none
}

/// Which airports get a dot, how big and in what tone (Systems Detail 16.2 item 1 and its table). Pure.
///
/// Not here: the airport-selected row (its other routes at 40%) and the browsing accents (a pending
/// choice, a paused route, a waiting charter), which the shell and later slices add. The tone is a role;
/// the theme gives it a colour.
public enum GlobeDots {
    /// A regional town is drawn only this far from every dot already drawn. [tune]
    public static let townRoomPt = 28.0
    /// A dot's radius: 2.5 pt at zoom 1 or less, 4 pt at zoom 2 or more, a ramp between. [tune]
    public static let smallRadiusPt = 2.5
    public static let largeRadiusPt = 4.0

    public static func radius(atZoom zoom: Double) -> Double {
        let t = min(max(zoom - 1, 0), 1)
        return smallRadiusPt + (largeRadiusPt - smallRadiusPt) * t
    }

    /// The dots to draw. Uncharted airports and the far side have none. Every curated charted or just-beyond
    /// airport has one; a town only if it is `townRoomPt` from every dot drawn before it (curated first, then
    /// towns by population, then ID). A dot in the rim zone is drawn, and so blocks, as one near the middle.
    public static func dots(from inputs: [DotInput], zoom: Double, mode: DotMode) -> [DrawnDot] {
        let visible = inputs.filter { $0.state != .uncharted && $0.depth > 0 }
        let curated = visible.filter { !$0.isTown }.sorted { $0.id < $1.id }
        let towns = visible.filter(\.isTown).sorted {
            $0.population != $1.population ? $0.population > $1.population : $0.id < $1.id
        }
        var kept = curated
        for town in towns where !kept.contains(where: { distance($0.point, town.point) < townRoomPt }) {
            kept.append(town)
        }
        let radius = radius(atZoom: zoom)
        return kept.map {
            DrawnDot(id: $0.id, point: $0.point, radius: radius, tone: tone(of: $0, mode: mode),
                     shape: $0.state == .justBeyond ? ($0.isBandOnly ? .brokenRing : .openRing) : .solid,
                     light: light(of: $0, mode: mode))
        }
    }

    /// The airports a tap may pick: those drawn (16.3 item 1).
    public static func pickable(from inputs: [DotInput]) -> [String] {
        dots(from: inputs, zoom: 2, mode: .browsing).map(\.id)
    }

    /// 16.2 table. The selected airport is full ink. Browsing: yours is full ink, just beyond and the other
    /// charted cities are quiet. Planning: only cities in this plane's reach are full ink, just beyond for this
    /// plane is an accent (a city just beyond across the map only keeps its quiet ring), and everything else, your own cities out of reach included, is quiet.
    private static func tone(of input: DotInput, mode: DotMode) -> DotTone {
        if input.isSelected { return .fullInk }
        switch mode {
        case .browsing:
            return (input.state == .charted && input.isYours) || input.isOnSelectedRoute ? .fullInk : .quiet
        case .planning:
            if input.isJustBeyondForPlane { return .accent }
            return input.inReach ? .fullInk : .quiet
        }
    }

    /// Only while planning: in reach is the brightest light, just beyond for this plane the dimmer one. The
    /// selected airport is neither.
    private static func light(of input: DotInput, mode: DotMode) -> DotLight {
        guard mode == .planning, !input.isSelected else { return .none }
        if input.isJustBeyondForPlane { return .beyond }
        return input.inReach ? .reach : .none
    }

    private static func distance(_ a: ScreenPoint, _ b: ScreenPoint) -> Double {
        hypot(a.x - b.x, a.y - b.y)
    }
}
