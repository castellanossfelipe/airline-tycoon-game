import JBGeo
import JBRules
import JBWorld

/// A player's action.
public enum Command: Codable, Equatable, Sendable {
    case createRoute(stops: [AirportID], planes: [PlaneID])
    case saveDesign(Design)
    case buyPlane(DesignID, name: String)
    /// Buy a plane built to these parts. They are saved as a design in the same command unless a
    /// design of exactly these parts is saved already (Systems Detail 3.3).
    case buyBuilt(PlaneSpec, name: String)
}

public enum Event: Codable, Equatable, Sendable {
    case routeCreated(RouteID)
    case designSaved(DesignID)
    case planeBought(PlaneID)
    /// Cities newly on the map, nearest first (4.5 item 6).
    case charted([AirportID])
}

/// Why a command was refused, for the UI to show.
public enum CommandError: Error, Equatable, Sendable {
    case unknownAirport(AirportID)
    case repeatedCity(AirportID)
    case tooFewStops
    case tooManyStops
    case unknownPlane(PlaneID)
    case planeInUse(PlaneID)
    case badName
    case nameTaken
    case unknownOption
    case notAvailable
    case unknownDesign
    case insufficientCash
    /// These stops are flown already, in this order or the reverse.
    case routeExists
    case cannotFly(RouteProblem)
}

public enum Engine {
    /// Player actions. Fails with a reason; never half-applies.
    public static func apply(_ command: Command, to state: GameState, world: World, maxStops: Int = 6)
        -> Result<(GameState, [Event]), CommandError> {
        applyCommand(command, to: state, world: world, maxStops: maxStops).map { grown, events in
            let charted = charting(grown, world: world)
            let added = charted.charted.subtracting(state.charted)
            guard !added.isEmpty else { return (charted, events) }
            let ordered = nearestFirst(added, from: origins(of: command, reached: grown.reached), world: world)
            return (charted, events + [.charted(ordered)])
        }
    }

    /// The cities `command` would chart if it were applied, nearest first (4.5 item 7), without
    /// applying it. `alsoReached` counts as reached too: the selected airport while planning, the
    /// stops and the city the pen last snapped to while drawing. It does not check whether the
    /// command would be refused, so a line of one stop can still show what its end would reach.
    public static func wouldChart(_ command: Command, on state: GameState, world: World,
                                  alsoReached: Set<AirportID> = []) -> [AirportID] {
        var hypothetical = state
        hypothetical.reached.formUnion(alsoReached)
        switch command {
        case let .createRoute(stops, _):
            hypothetical.reached.formUnion(stops)
        case let .saveDesign(design):
            hypothetical.designs[DesignID("preview")] = design
        case let .buyPlane(designID, _):
            if let design = state.designs[designID] {
                hypothetical.fleet[PlaneID("preview")] = Plane(id: PlaneID("preview"), name: "", spec: design.spec)
            }
        case let .buyBuilt(spec, _):
            hypothetical.fleet[PlaneID("preview")] = Plane(id: PlaneID("preview"), name: "", spec: spec)
        }
        let added = charting(hypothetical, world: world).charted.subtracting(state.charted)
        return nearestFirst(added, from: origins(of: command, reached: hypothetical.reached), world: world)
    }

    /// The airports the player acted on: a route's first stop; otherwise the cities reached.
    private static func origins(of command: Command, reached: Set<AirportID>) -> Set<AirportID> {
        if case let .createRoute(stops, _) = command, let first = stops.first { return [first] }
        return reached
    }

    /// Nearest to any of the origins first; ties by code, so the same state gives the same list.
    private static func nearestFirst(_ cities: Set<AirportID>, from origins: Set<AirportID>,
                                     world: World) -> [AirportID] {
        let places = origins.compactMap { world.airport($0)?.place }
        func nearestKm(_ id: AirportID) -> Double {
            guard let place = world.airport(id)?.place else { return .infinity }
            return places.map { GreatCircle.distanceKm(from: $0, to: place) }.min() ?? .infinity
        }
        return cities.sorted { (nearestKm($0), $0.code) < (nearestKm($1), $1.code) }
    }

    /// Every spec the airline has: each saved design and each plane in the fleet (4.5 item 2).
    static func reachSet(of state: GameState) -> [PlaneSpec] {
        Array(Set(state.designs.values.map(\.spec) + state.fleet.values.map(\.spec)))
    }

    /// Grows `charted` to what the reached cities and the reach set can fly to: a union, never a
    /// removal. The shell calls it after a new game and after a load; `apply` calls it after each
    /// command.
    public static func charting(_ state: GameState, world: World) -> GameState {
        var state = state
        state.charted.formUnion(chartingResult(of: state, world: world).charted)
        return state
    }

    /// What the airline's reach shows right now: the charted cities and, for the map's open rings,
    /// the cities just beyond. Never stored (4.5 item 4).
    public static func chartingResult(of state: GameState, world: World) -> ChartingResult {
        Charting.compute(reached: state.reached, charted: state.charted, specs: reachSet(of: state),
                         world: world, wind: world.wind)
    }

    private static func applyCommand(_ command: Command, to state: GameState, world: World, maxStops: Int)
        -> Result<(GameState, [Event]), CommandError> {
        var state = state
        switch command {
        case let .createRoute(stops, planes):
            switch checkedRoute(stops: stops, planes: planes, state: state, world: world, maxStops: maxStops) {
            case let .failure(error): return .failure(error)
            case let .success(route):
                if let reason = route.reason { return .failure(.cannotFly(reason)) }
            }
            // Nothing removes a route yet, so the count names the next one.
            let id = RouteID("route-\(state.routes.count + 1)")
            state.routes[id] = Route(id: id, stops: stops, planes: planes, openedAt: state.simTime)
            // Every stop is reached from now on, even if the route is later edited or paused (4.5 item 1).
            state.reached.formUnion(stops)
            return .success((state, [.routeCreated(id)]))

        case var .saveDesign(design):
            design.name = Names.trimmed(design.name)
            if let error = refusal(ofDesign: design, state: state, world: world) {
                return .failure(error)
            }
            state.designCount += 1
            let id = DesignID("design-\(state.designCount)")
            state.designs[id] = design
            return .success((state, [.designSaved(id)]))

        case let .buyPlane(designID, name):
            guard let design = state.designs[designID] else { return .failure(.unknownDesign) }
            return buy(design.spec, name: name, state: state, world: world).map { ($0, [.planeBought(planeID(in: $0))]) }

        case let .buyBuilt(spec, name):
            var events: [Event] = []
            var bought = state
            // The latest saved design of exactly these parts, or else a new one with the default name.
            if state.designs.values.contains(where: { $0.spec == spec }) == false {
                guard DesignRules.stats(of: spec, in: world.planes) != nil else { return .failure(.unknownOption) }
                guard DesignRules.isAvailable(spec, in: world.planes) else { return .failure(.notAvailable) }
                bought.designCount += 1
                let id = DesignID("design-\(bought.designCount)")
                bought.designs[id] = Design(name: defaultName(for: spec, in: state, world: world), spec: spec)
                events.append(.designSaved(id))
            }
            return buy(spec, name: name, state: bought, world: world).map { grown in
                (grown, events + [.planeBought(planeID(in: grown))])
            }
        }
    }

    /// The plane the last purchase added.
    private static func planeID(in state: GameState) -> PlaneID { PlaneID("plane-\(state.planeCount)") }

    /// Charges the price and adds an idle plane; refuses without changing anything.
    private static func buy(_ spec: PlaneSpec, name: String, state: GameState, world: World)
        -> Result<GameState, CommandError> {
        var state = state
        guard let stats = DesignRules.stats(of: spec, in: world.planes) else { return .failure(.unknownOption) }
        guard DesignRules.isAvailable(spec, in: world.planes) else { return .failure(.notAvailable) }
        // No name at all is an unnamed plane; one that is given must be a name.
        let stored = Names.trimmed(name)
        guard name.isEmpty || Names.length.contains(stored.count) else { return .failure(.badName) }
        // Cash never goes below zero; paying all of it is allowed.
        guard state.cash.dollars >= stats.priceDollars else { return .failure(.insufficientCash) }
        state.cash.dollars -= stats.priceDollars
        state.planeCount += 1
        let id = PlaneID("plane-\(state.planeCount)")
        state.fleet[id] = Plane(id: id, name: stored, spec: spec)
        return .success(state)
    }

    /// "<Type> <n>": n counts the designs of that type, plus one, and goes up until the name is
    /// free, ignoring case (Systems Detail 3.3).
    private static func defaultName(for spec: PlaneSpec, in state: GameState, world: World) -> String {
        let type = world.planes.type(spec.type)?.name ?? spec.type.value
        let taken = Set(state.designs.values.map { Names.trimmed($0.name).lowercased() })
        var n = state.designs.values.filter { $0.spec.type == spec.type }.count + 1
        while taken.contains("\(type) \(n)".lowercased()) { n += 1 }
        return "\(type) \(n)"
    }

    /// Moves the world forward. The same code for live play and time away (Systems Detail 1.3).
    /// Nothing changes the rate in S0.4, so there are no breakpoints yet.
    public static func advance(_ state: GameState, by dt: FlightHours) -> GameState {
        guard dt.value.isFinite, dt.value > 0 else { return state }
        var state = state
        if !state.routes.isEmpty {
            state.cash.dollars += Placeholders.profitPerFh.dollars * dt.value
        }
        state.simTime.value += dt.value
        return state
    }

    /// Systems Detail 1.1.
    static let secondsPerFlightHour = 60.0

    /// Advances once over the whole gap up to the wall-clock time the shell read, and notes it.
    public static func catchUp(_ state: GameState, toWallSeconds now: Double) -> GameState {
        guard now.isFinite else { return state }
        let gap = now - (state.wallClockSeconds ?? now)
        var state = advance(state, by: FlightHours(gap / secondsPerFlightHour))
        state.wallClockSeconds = now
        return state
    }

    static func refusal(ofDesign design: Design, state: GameState, world: World) -> CommandError? {
        guard Names.length.contains(design.name.count) else { return .badName }
        let name = design.name.lowercased()
        // An older save may hold a name with spaces round it.
        guard !state.designs.values.contains(where: { Names.trimmed($0.name).lowercased() == name }) else {
            return .nameTaken
        }
        guard DesignRules.stats(of: design.spec, in: world.planes) != nil else { return .unknownOption }
        guard DesignRules.isAvailable(design.spec, in: world.planes) else { return .notAvailable }
        return nil
    }

    /// Systems Detail 5.1: a route has 2 to 6 stops and can't visit the same city twice.
    static func refusal(ofStops stops: [AirportID], world: World, maxStops: Int = 6) -> CommandError? {
        guard stops.count >= 2 else { return .tooFewStops }
        guard stops.count <= maxStops else { return .tooManyStops }
        var seen: Set<AirportID> = []
        for stop in stops {
            guard world.airport(stop) != nil else { return .unknownAirport(stop) }
            guard seen.insert(stop).inserted else { return .repeatedCity(stop) }
        }
        return nil
    }

    static func refusal(ofPlanes planes: [PlaneID], state: GameState) -> CommandError? {
        var busy = Set(state.routes.values.flatMap(\.planes))
        for plane in planes {
            guard state.fleet[plane] != nil else { return .unknownPlane(plane) }
            guard busy.insert(plane).inserted else { return .planeInUse(plane) }
        }
        return nil
    }
}
