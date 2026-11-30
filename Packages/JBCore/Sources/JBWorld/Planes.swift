/// A plane type's stable name, as `planes_era3.json` writes it. Saves store it.
public struct PlaneTypeID: Codable, Hashable, Sendable {
    public let value: String

    public init(_ value: String) {
        self.value = value
    }

    public init(from decoder: any Decoder) throws {
        value = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}

/// A part option's stable name within its slot. Saves store it.
public struct PartID: Codable, Hashable, Sendable {
    public let value: String

    public init(_ value: String) {
        self.value = value
    }

    public init(from decoder: any Decoder) throws {
        value = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }

    /// The option every slot has, and every starting plane.
    public static let standard = PartID("standard")
}

/// The four slots of a plane (Systems Detail 3.2).
public enum PartSlot: String, Codable, Sendable, CaseIterable {
    case wings, engines, tanks, cabin
}

/// Systems Detail 3.1.
public struct PlaneType: Codable, Equatable, Sendable {
    public var id: PlaneTypeID
    public var name: String
    public var engines: Int
    public var seats: Int
    /// In still air.
    public var rangeKm: Double
    public var cruiseKmh: Double
    /// At sea level.
    public var runwayNeedM: Double
    public var pressurized: Bool
    /// When it arrives, as the document words it. The calendar will replace this.
    public var arrives: String
    public var priceDollars: Double
    public var runningCostPerFhDollars: Double
    /// Whether this build of the game offers it.
    public var available: Bool

    public init(id: PlaneTypeID, name: String, engines: Int, seats: Int, rangeKm: Double,
                cruiseKmh: Double, runwayNeedM: Double, pressurized: Bool, arrives: String,
                priceDollars: Double, runningCostPerFhDollars: Double, available: Bool) {
        self.id = id
        self.name = name
        self.engines = engines
        self.seats = seats
        self.rangeKm = rangeKm
        self.cruiseKmh = cruiseKmh
        self.runwayNeedM = runwayNeedM
        self.pressurized = pressurized
        self.arrives = arrives
        self.priceDollars = priceDollars
        self.runningCostPerFhDollars = runningCostPerFhDollars
        self.available = available
    }
}

/// What opens an option. Only the fields its key names are there.
public struct PartKey: Codable, Equatable, Sendable {
    public var start: Bool?
    public var fromYear: Int?
    public var milestone: String?
    public var engineering: String?
    public var pressurizedOnly: Bool?

    public init(start: Bool? = nil, fromYear: Int? = nil, milestone: String? = nil,
                engineering: String? = nil, pressurizedOnly: Bool? = nil) {
        self.start = start
        self.fromYear = fromYear
        self.milestone = milestone
        self.engineering = engineering
        self.pressurizedOnly = pressurizedOnly
    }
}

/// One option of a slot (Systems Detail 3.2). Each number multiplies the type's.
public struct PartOption: Codable, Equatable, Sendable {
    public var id: PartID
    public var name: String
    public var range: Double
    public var cruise: Double
    public var runway: Double
    public var seats: Double
    public var price: Double
    public var fuelCost: Double
    public var fares: Double
    public var key: PartKey
    /// Whether this build of the game offers it.
    public var available: Bool
}

/// Every plane type and part option there is.
public struct PlaneCatalog: Codable, Equatable, Sendable {
    public struct Parts: Codable, Equatable, Sendable {
        public var wings: [PartOption]
        public var engines: [PartOption]
        public var tanks: [PartOption]
        public var cabin: [PartOption]
    }

    public var types: [PlaneType]
    public var parts: Parts

    public static let empty = PlaneCatalog(types: [], parts: Parts(wings: [], engines: [], tanks: [], cabin: []))

    public func type(_ id: PlaneTypeID) -> PlaneType? {
        types.first { $0.id == id }
    }

    public func options(in slot: PartSlot) -> [PartOption] {
        switch slot {
        case .wings: parts.wings
        case .engines: parts.engines
        case .tanks: parts.tanks
        case .cabin: parts.cabin
        }
    }

    public func option(_ id: PartID, in slot: PartSlot) -> PartOption? {
        options(in: slot).first { $0.id == id }
    }
}
