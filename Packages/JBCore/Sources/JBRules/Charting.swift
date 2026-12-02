import JBGeo
import JBWorld

/// What the airline's reach shows on the map (Systems Detail 4.5).
public struct ChartingResult: Equatable, Sendable {
    public var charted: Set<AirportID>
}

public enum Charting {
    /// Stub: signature only, so the first test fails on its assertion. Logic comes test by test.
    public static func compute(reached: Set<AirportID>, specs: [PlaneSpec], world: World,
                               wind: WindGrid) -> ChartingResult {
        ChartingResult(charted: [])
    }
}
