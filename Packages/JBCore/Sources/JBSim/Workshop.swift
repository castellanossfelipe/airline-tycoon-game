import Foundation
import JBGeo
import JBRules
import JBWorld

/// What the workshop holds and shows (Systems Detail 16): the design being put together, the
/// airport its ring is drawn from, the ring, and whether it can be bought. No rule of its own
/// beyond the part keys of 3.2; the numbers are the core's.
public struct Workshop: Equatable, Sendable {
    /// A number of a design that a part can change.
    public enum Stat: Equatable, Hashable, Sendable, CaseIterable {
        case range, cruise, runway, seats, price, fuelCost
    }

    /// What an option does to one number, shown before it is tapped.
    public struct Effect: Equatable, Sendable {
        public var stat: Stat
        public var percent: Int

        public init(stat: Stat, percent: Int) {
            self.stat = stat
            self.percent = percent
        }
    }

    /// One option of a slot, for the type on the bench.
    public struct Choice: Equatable, Sendable {
        public var id: PartID
        public var name: String
        /// Whether it can be chosen now.
        public var offered: Bool
        public var selected: Bool
        public var effects: [Effect]
    }

    /// What the buy button says.
    public enum Buying: Equatable, Sendable {
        case ready(DesignID, priceDollars: Double)
        case cashShort(priceDollars: Double, shortDollars: Double)
        /// A plane is bought from a saved design.
        case notSaved(priceDollars: Double)
        /// The catalog does not offer this design.
        case unavailable
    }

    public private(set) var spec = PlaneSpec.startingDakota
    /// Where the ring is drawn from; nil draws none.
    public private(set) var airport: AirportID?
    /// How far the design reaches on 72 bearings from the airport, clockwise from north; empty with
    /// no airport. As of the last `updateRing`.
    public private(set) var ringKm: [Double] = []
    /// How often the ring has been worked out.
    public private(set) var ringsComputed = 0
    private var ringFor: RingKey?

    /// A ring is worked out again only for another design or airport (Systems Detail 4.4).
    private struct RingKey: Equatable, Sendable {
        var spec: PlaneSpec
        var airport: AirportID?
    }

    public init(airport: AirportID?) {
        self.airport = airport
    }

    /// The selected airport, or else where the oldest route starts.
    public static func openingAirport(selected: AirportID?, state: GameState) -> AirportID? {
        let oldest = state.routes.values.min { ($0.openedAt.value, $0.id.value) < ($1.openedAt.value, $1.id.value) }
        return selected ?? oldest?.stops.first
    }

    /// A tap on the globe while the workshop is up moves the ring. It never opens a route.
    public mutating func tap(_ picked: AirportID?) {
        if let picked { airport = picked }
    }

    /// The cities saving the design on screen would chart, nearest first, counting the ring's airport as
    /// reached (Systems Detail 4.5 item 7). Shown as dim light; nothing changes until it is saved.
    public func wouldChart(on state: GameState, world: World) -> [AirportID] {
        guard let airport else { return [] }
        return Engine.wouldChart(.saveDesign(Design(name: "", spec: spec)), on: state, world: world,
                                 alsoReached: [airport])
    }

    public func stats(in world: World) -> DesignStats? {
        DesignRules.stats(of: spec, in: world.planes)
    }

    /// The take-off of this design at the ring's airport; nil with none.
    public func runway(in world: World) -> RunwayFactor? {
        guard let airport = airport.flatMap(world.airport), let stats = stats(in: world) else { return nil }
        return RunwayFactor.at(airport, for: stats)
    }

    /// That take-off in words.
    public func runwayLine(in world: World) -> String? {
        switch runway(in: world) {
        case nil: nil
        case .full: "Runway ok"
        // Rounded down, so that a lighter take-off never reads ×1.00. The hair added keeps an exact
        // hundredth from dropping to the one below.
        case let .lighter(factor):
            "Lighter: range ×" + String(format: "%.2f", (factor * 100 + 1e-9).rounded(.down) / 100)
        case .unusable: "Runway too short here"
        }
    }

    /// The types that can be bought.
    public func types(in world: World) -> [PlaneType] {
        world.planes.types.filter(\.available)
    }

    public mutating func choose(type: PlaneTypeID, in world: World) {
        guard types(in: world).contains(where: { $0.id == type }) else { return }
        spec.type = type
        // A part the new type cannot have goes back to Standard.
        for slot in PartSlot.allCases {
            let chosen = spec[slot]
            if !(world.planes.option(chosen, in: slot).map { offers($0, in: slot, world: world) } ?? false) {
                spec[slot] = .standard
            }
        }
    }

    public func choices(for slot: PartSlot, in world: World) -> [Choice] {
        world.planes.options(in: slot).map { option in
            Choice(id: option.id, name: option.name, offered: offers(option, in: slot, world: world),
                   selected: spec[slot] == option.id, effects: Self.effects(of: option))
        }
    }

    public mutating func choose(_ part: PartID, for slot: PartSlot, in world: World) {
        guard let option = world.planes.option(part, in: slot), offers(option, in: slot, world: world) else {
            return
        }
        spec[slot] = part
    }

    /// Works the ring out again if the design or the airport has changed since it last was.
    public mutating func updateRing(in world: World, wind: WindGrid) {
        let key = RingKey(spec: spec, airport: airport)
        guard key != ringFor else { return }
        ringFor = key
        guard let centre = airport.flatMap(world.airport)?.place, let stats = stats(in: world),
              let takeoff = runway(in: world)
        else {
            ringKm = []
            return
        }
        // The take-off shortens the range every way alike; where there is none the ring is all 0.
        ringKm = RangeRing.windDistancesKm(around: centre, stillAirRangeKm: stats.rangeKm * takeoff.rangeFactor,
                                           cruiseKmh: stats.cruiseKmh, wind: wind)
        ringsComputed += 1
    }

    /// A camera zoom that holds the longest ring a design of this type can reach. It depends on the
    /// type alone, so that changing a part moves the ring and not the view. [tune]
    public func ringZoom(in world: World) -> Double {
        guard let type = world.planes.type(spec.type) else { return GlobeCamera.zoomRange.lowerBound }
        func longest(_ slot: PartSlot) -> Double {
            world.planes.options(in: slot).filter { offers($0, in: slot, world: world) }.map(\.range).max() ?? 1
        }
        // A tailwind adds to the still-air range; a fifth covers the built wind.
        let reachKm = type.rangeKm * longest(.wings) * longest(.engines) * longest(.tanks) * 1.2
        let angle = min(reachKm / Earth.radiusKm, .pi / 2)
        // At zoom 1 the globe's radius is half the view's shorter side; leave a margin inside it.
        return min(max(0.8 / sin(angle), GlobeCamera.zoomRange.lowerBound), GlobeCamera.zoomRange.upperBound)
    }

    /// The latest saved design with exactly these parts.
    public func savedDesign(in state: GameState) -> DesignID? {
        state.designs.filter { $0.value.spec == spec }.keys.max()
    }

    public func buying(in state: GameState, world: World) -> Buying {
        guard let price = stats(in: world)?.priceDollars, DesignRules.isAvailable(spec, in: world.planes) else {
            return .unavailable
        }
        let short = price - state.cash.dollars
        guard short <= 0 else { return .cashShort(priceDollars: price, shortDollars: short) }
        guard let saved = savedDesign(in: state) else { return .notSaved(priceDollars: price) }
        return .ready(saved, priceDollars: price)
    }

    /// Open by the core's rule, and sleeper berths and their like only on pressurized types.
    private func offers(_ option: PartOption, in slot: PartSlot, world: World) -> Bool {
        guard let type = world.planes.type(spec.type) else { return false }
        // The option on its own, with Standard in every other slot.
        var alone = PlaneSpec(type: spec.type)
        alone[slot] = option.id
        return DesignRules.isAvailable(alone, in: world.planes)
            && (type.pressurized || option.key.pressurizedOnly != true)
    }

    private static func effects(of option: PartOption) -> [Effect] {
        [(Stat.range, option.range), (.cruise, option.cruise), (.runway, option.runway), (.seats, option.seats),
         (.price, option.price), (.fuelCost, option.fuelCost)]
            .filter { $0.1 != 1 }
            .map { Effect(stat: $0.0, percent: Int((($0.1 - 1) * 100).rounded())) }
    }
}

extension PlaneSpec {
    /// The part in a slot.
    public subscript(slot: PartSlot) -> PartID {
        get {
            switch slot {
            case .wings: wings
            case .engines: engines
            case .tanks: tanks
            case .cabin: cabin
            }
        }
        set {
            switch slot {
            case .wings: wings = newValue
            case .engines: engines = newValue
            case .tanks: tanks = newValue
            case .cabin: cabin = newValue
            }
        }
    }
}
