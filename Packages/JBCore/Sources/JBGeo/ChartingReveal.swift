import Foundation

/// How newly charted cities are drawn in (Systems Detail 16.7 item 9). Pure: the shell reads the clock and
/// asks each step for its opacity.
public enum ChartingReveal {
    /// Each city fades in over this long. [tune]
    public static let fadeS = 0.3
    /// All the cities are in by then, however many. [tune]
    public static let totalS = 0.6

    public struct Step: Equatable, Sendable {
        public var id: String
        public var startS: Double
        public var durationS: Double

        public init(id: String, startS: Double, durationS: Double) {
            self.id = id
            self.startS = startS
            self.durationS = durationS
        }

        /// 0 before the fade, 1 after it, a straight ramp between.
        public func opacity(at timeS: Double) -> Double {
            min(max((timeS - startS) / durationS, 0), 1)
        }
    }

    /// The cities in the order given (nearest first), each starting a little after the one before so that
    /// the last is fully in by `totalS`. With Reduce Motion they fade together, with no order.
    public static func steps(for ids: [String], reduceMotion: Bool) -> [Step] {
        let gapS = reduceMotion || ids.count < 2 ? 0 : min(fadeS, (totalS - fadeS) / Double(ids.count - 1))
        return ids.enumerated().map { Step(id: $1, startS: Double($0) * gapS, durationS: fadeS) }
    }

    /// When the last city is fully in.
    public static func endS(of steps: [Step]) -> Double {
        steps.map { $0.startS + $0.durationS }.max() ?? 0
    }
}
