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
    case solid, openRing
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

    public init(id: String, point: ScreenPoint, depth: Double, isTown: Bool, population: Double, state: ReachState,
                isYours: Bool, inReach: Bool, isSelected: Bool = false) {
        self.id = id
        self.point = point
        self.depth = depth
        self.isTown = isTown
        self.population = population
        self.state = state
        self.isYours = isYours
        self.inReach = inReach
        self.isSelected = isSelected
    }
}

public struct DrawnDot: Equatable, Sendable {
    public var id: String
    public var point: ScreenPoint
    public var radius: Double
    public var tone: DotTone
    public var shape: DotShape
}

public enum GlobeDots {
    public static func dots(from inputs: [DotInput], zoom: Double, mode: DotMode) -> [DrawnDot] { [] }

    public static func pickable(from inputs: [DotInput]) -> [String] { [] }
}
