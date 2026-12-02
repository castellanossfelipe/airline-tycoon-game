import JBGeo
import JBWorld

/// What the airline's reach shows on the map (Systems Detail 4.5).
public struct ChartingResult: Equatable, Sendable {
    public var charted: Set<AirportID>
}

public enum Charting {
    /// Reached cities are charted; the leg checks come test by test.
    public static func compute(reached: Set<AirportID>, specs: [PlaneSpec], world: World,
                               wind: WindGrid) -> ChartingResult {
        ChartingResult(charted: reached)
    }
}
