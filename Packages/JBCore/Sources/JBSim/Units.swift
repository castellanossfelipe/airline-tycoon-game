/// Sim time, in flight hours (Systems Detail 1.1).
public struct FlightHours: Codable, Equatable, Comparable, Sendable {
    public var value: Double

    public init(_ value: Double) {
        self.value = value
    }

    public static func < (a: FlightHours, b: FlightHours) -> Bool { a.value < b.value }
}

public struct Money: Codable, Equatable, Comparable, Sendable {
    public var dollars: Double

    public init(_ dollars: Double) {
        self.dollars = dollars
    }

    public static func < (a: Money, b: Money) -> Bool { a.dollars < b.dollars }
}
