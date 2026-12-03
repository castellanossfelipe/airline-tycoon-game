import JBGeo

/// A fixed scene for timing the globe on a phone (Development Plan S1.6, task 1; ADR 0002). It is not
/// the game: it names airports and kinds of dot, and the shell turns them into drawing. Everything
/// follows from the airports by a fixed rule, with no randomness.
public struct StressScene: Equatable, Sendable {
    public struct Arc: Equatable, Sendable {
        public var from: AirportID
        public var to: AirportID
    }

    /// The three ways the globe draws a dot, so each draw path is timed.
    public enum DotKind: Equatable, Sendable {
        case other, yours, selected
    }

    public struct Dot: Equatable, Sendable {
        public var airport: AirportID
        public var kind: DotKind
    }

    public var arcs: [Arc]
    public var dots: [Dot]
    /// None until the label layout exists (S1.6, T2); T5 measures again with names.
    public var labels: [String]

    public static let arcCount = 60
    /// Legs under this are "short", legs from `longKm` up are ocean-crossing scale. [tune]
    static let shortKm = 1_500.0
    static let longKm = 4_000.0
    /// Of the 60: legs across ±180°, short legs, long legs.
    static let mix = (antimeridian: 4, short: 28, long: 28)

    /// Pairs go by airport ID order, so the file's order does not matter. Each class takes evenly spaced
    /// pairs from its own list, which gives the same scene for the same world.
    public static func make(airports: [Airport]) -> StressScene {
        let sorted = airports.sorted { $0.id.code < $1.id.code }
        var crossing: [Arc] = [], short: [Arc] = [], long: [Arc] = []
        for (i, a) in sorted.enumerated() {
            for b in sorted[(i + 1)...] {
                let arc = Arc(from: a.id, to: b.id)
                if abs(a.lonDeg - b.lonDeg) > 180 {
                    crossing.append(arc)
                    continue
                }
                let km = GreatCircle.distanceKm(from: a.place, to: b.place)
                if km < shortKm { short.append(arc) } else if km >= longKm { long.append(arc) }
            }
        }
        let arcs = spread(crossing, mix.antimeridian) + spread(short, mix.short) + spread(long, mix.long)
        let kinds: [DotKind] = [.other, .yours, .selected]
        let dots = sorted.enumerated().map { Dot(airport: $1.id, kind: kinds[$0 % kinds.count]) }
        return StressScene(arcs: arcs, dots: dots, labels: [])
    }

    /// `count` items at even steps through `items`; all of them if there are fewer.
    private static func spread(_ items: [Arc], _ count: Int) -> [Arc] {
        guard items.count > count else { return items }
        return (0..<count).map { items[$0 * items.count / count] }
    }
}
