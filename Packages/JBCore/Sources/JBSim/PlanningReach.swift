import JBRules
import JBWorld

/// What one plane can do from one airport (Systems Detail 16.2 table, planning).
public struct PlanningReach: Equatable, Sendable {
    public var inReach: Set<AirportID>
    public var justBeyond: [AirportID: Gap]
}

extension Engine {
    public static func planningReach(from: AirportID, spec: PlaneSpec, world: World) -> PlanningReach {
        PlanningReach(inReach: [], justBeyond: [:])
    }
}

public enum GapText {
    public static func text(_ gap: Gap) -> String { "" }
}

public struct NamedGap: Equatable, Sendable {
    public var id: AirportID
    public var text: String
}

public enum JustBeyondNames {
    public static func choose(_ gaps: [AirportID: Gap], planning: Bool) -> [NamedGap] { [] }
}

extension GameState {
    public func pickWeight(of airport: AirportID, inReach: Set<AirportID>, justBeyond: Set<AirportID>) -> Double { 1 }
}
