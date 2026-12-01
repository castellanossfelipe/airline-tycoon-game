import JBWorld

/// What a runway lets a design take off with (Systems Detail 4.2). Only take-off is checked.
public enum RunwayFactor: Equatable, Sendable {
    case full
    /// Takes off lighter: the range is multiplied by this.
    case lighter(Double)
    case unusable

    /// Under this share of the need the runway is no use at all.
    static let lowestRatio = 0.7

    /// The runway the design needs there: more for a high field and more for a hot one.
    public static func needM(of stats: DesignStats, at airport: Airport) -> Double {
        stats.runwayNeedM * (1 + 0.06 * Double(airport.elevationFt) / 1_000) * (airport.hot ? 1.15 : 1)
    }

    public static func at(_ airport: Airport, for stats: DesignStats) -> RunwayFactor {
        let ratio = airport.baseRunwayM / needM(of: stats, at: airport)
        if ratio >= 1 { return .full }
        return ratio >= lowestRatio ? .lighter(ratio) : .unusable
    }

    /// What the range is multiplied by; 0 where the design cannot take off.
    public var rangeFactor: Double {
        switch self {
        case .full: 1
        case let .lighter(ratio): ratio
        case .unusable: 0
        }
    }
}
