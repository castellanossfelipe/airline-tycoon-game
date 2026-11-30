import JBWorld

/// What a design can do and what it costs.
public struct DesignStats: Codable, Equatable, Sendable {
    /// In still air.
    public var rangeKm: Double
    public var cruiseKmh: Double
    /// At sea level.
    public var runwayNeedM: Double
    public var seats: Int
    public var priceDollars: Double
    /// Kept and shown; running cost does not apply it yet.
    public var fuelCost: Double
}

public enum DesignRules {
    /// Systems Detail 3.2, 3.3 and 4.1: multipliers stack by multiplying. Nil if the catalog does
    /// not have the type or one of the options.
    public static func stats(of spec: PlaneSpec, in catalog: PlaneCatalog) -> DesignStats? {
        guard let type = catalog.type(spec.type),
              let wings = catalog.option(spec.wings, in: .wings),
              let engines = catalog.option(spec.engines, in: .engines),
              let tanks = catalog.option(spec.tanks, in: .tanks),
              let cabin = catalog.option(spec.cabin, in: .cabin)
        else { return nil }
        let seats = Double(type.seats) * tanks.seats * cabin.seats
        let price = type.priceDollars * wings.price * engines.price * tanks.price * cabin.price
        return DesignStats(
            rangeKm: type.rangeKm * wings.range * engines.range * tanks.range,
            cruiseKmh: type.cruiseKmh * wings.cruise * engines.cruise,
            runwayNeedM: type.runwayNeedM * wings.runway * engines.runway,
            seats: Int(seats.rounded(.down)),
            priceDollars: price.rounded(),
            fuelCost: engines.fuelCost)
    }
}
