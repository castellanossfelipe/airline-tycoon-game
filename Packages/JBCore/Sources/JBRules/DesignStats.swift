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

    public init(rangeKm: Double, cruiseKmh: Double, runwayNeedM: Double, seats: Int, priceDollars: Double,
                fuelCost: Double) {
        self.rangeKm = rangeKm
        self.cruiseKmh = cruiseKmh
        self.runwayNeedM = runwayNeedM
        self.seats = seats
        self.priceDollars = priceDollars
        self.fuelCost = fuelCost
    }
}

public enum DesignRules {
    /// A stand-in, not a rule: until there is a calendar, every option whose key is the start or a
    /// year up to this one is open.
    public static let placeholderYear = 1950

    /// Whether the design can be saved and bought: the build offers the type and each option, and
    /// each option's key is open. False for anything the catalog does not have.
    public static func isAvailable(_ spec: PlaneSpec, in catalog: PlaneCatalog) -> Bool {
        guard catalog.type(spec.type)?.available == true else { return false }
        let chosen: [(PartID, PartSlot)] = [(spec.wings, .wings), (spec.engines, .engines),
                                            (spec.tanks, .tanks), (spec.cabin, .cabin)]
        return chosen.allSatisfy { id, slot in
            guard let option = catalog.option(id, in: slot), option.available else { return false }
            // A milestone cannot be earned yet.
            return option.key.start == true || option.key.fromYear.map { $0 <= placeholderYear } == true
        }
    }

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
