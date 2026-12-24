import JBGeo
import JBRules
import JBWorld

/// What the player is planning on the globe: the airport selected, the plane that would fly, and the
/// line whose route card is up. The rules about what can be flown are the engine's; this holds what was
/// tapped and drawn, and what Undo and a double-tap take back (Systems Detail 16.3 items 6 and 7).
public struct Planning: Equatable, Sendable {
    /// What a tap came to.
    public enum TapOutcome: Equatable, Sendable {
        /// Nothing changed: a tap on the start or a middle stop, an empty tap with a line up.
        case unchanged
        /// An airport was selected, or deselected.
        case selected
        /// The line was started, gone on, shortened or its failing end replaced.
        case lineChanged
        /// A line holds this many stops and no more.
        case refused(maxStops: Int)
    }

    /// What a double-tap takes the line back to: it as it was before a tap.
    private struct Mark: Equatable, Sendable {
        var destination: AirportID?
        var via: [AirportID]
        var undoSteps: [[AirportID]]
        var meant: [AirportID]
    }

    public private(set) var selected: AirportID?
    /// The far end of the line drawn; nil while no route card is up.
    public private(set) var destination: AirportID?
    /// The stops between the selected airport and the destination, in order.
    public private(set) var via: [AirportID] = []
    /// The plane asked for with "Change plane" or just bought; nil takes the oldest idle one.
    private var chosen: PlaneID?
    /// The airports the last change to the line's end could have meant, the one chosen first.
    private var meant: [AirportID] = []
    /// The lines before each change, latest last; a line of one stop is the start alone (16.3 item 6).
    private var undoSteps: [[AirportID]] = []
    /// The line before each of the last two taps that changed something, for a double-tap to go back to.
    private var tapMarks: [Mark] = []

    /// Every stop of the line the card is for.
    public var stops: [AirportID] {
        guard let selected, let destination else { return [] }
        return [selected] + via + [destination]
    }

    public init() {}

    // MARK: Tapping

    /// A tap on the globe (Systems Detail 16.3 item 6), on `picked` or on no airport. `alsoHere` are the other
    /// airports within the pick radius, best first. With a plane to plan with:
    /// - no line: a lit or just-beyond city starts one from the selected airport; any other selects;
    /// - a line up: the last stop comes out; the start and the middle stops change nothing; any other city is
    ///   tried, going on from the last good stop (so it replaces a failing end) unless the line holds
    ///   `maxStops` (then it is refused, and with `maxStops` 2 it replaces the end);
    /// - an empty tap changes nothing with a line up and deselects without one.
    /// It never opens a route.
    @discardableResult
    public mutating func tap(_ picked: AirportID?, alsoHere: [AirportID] = [], in state: GameState, world: World,
                             maxStops: Int = 6) -> TapOutcome {
        let mark = Mark(destination: destination, via: via, undoSteps: undoSteps, meant: meant)
        let marks = tapMarks
        let outcome = judge(picked, alsoHere: alsoHere, in: state, world: world, maxStops: maxStops)
        switch outcome {
        case .unchanged, .refused: break
        case .selected, .lineChanged: tapMarks = Array((marks + [mark]).suffix(2))
        }
        return outcome
    }

    private mutating func judge(_ picked: AirportID?, alsoHere: [AirportID], in state: GameState, world: World,
                                maxStops: Int) -> TapOutcome {
        guard let picked else {
            guard destination == nil, selected != nil else { return .unchanged }
            select(nil)
            return .selected
        }
        guard let start = selected, let plane = plane(in: state), let spec = state.fleet[plane]?.spec else {
            guard picked != selected else { return .unchanged }
            select(picked)
            return .selected
        }
        let line = stops
        if line.isEmpty {
            guard picked != start else { return .unchanged }
            let reach = Engine.planningReach(from: start, spec: spec, world: world)
            guard reach.inReach.contains(picked) || reach.justBeyond[picked] != nil else {
                select(picked)
                return .selected
            }
            change(to: [start, picked], meant: [picked] + alsoHere)
            return .lineChanged
        }
        if let index = line.firstIndex(of: picked) {
            guard index == line.count - 1 else { return .unchanged }
            if line.count == 2 {
                dismissCard()
            } else {
                change(to: Array(line.dropLast()), meant: [])
            }
            return .lineChanged
        }
        // Goes on from the last stop; a failing end is replaced, and only it, so a tap never takes out more
        // than the one stop it is asked to.
        var new = (lastLegFails(in: state, world: world) ? Array(line.dropLast()) : line) + [picked]
        if new.count > maxStops {
            guard maxStops == 2 else { return .refused(maxStops: maxStops) }
            new = [start, picked]
        }
        change(to: new, meant: [picked] + alsoHere)
        return .lineChanged
    }

    /// Puts the line to `new` (two stops or more), keeping what it was as a step to undo.
    private mutating func change(to new: [AirportID], meant chips: [AirportID]) {
        let before = stops.isEmpty ? selected.map { [$0] } ?? [] : stops
        if !before.isEmpty { undoSteps.append(before) }
        set(new)
        meant = chips
    }

    private mutating func set(_ new: [AirportID]) {
        guard new.count >= 2, let last = new.last else {
            destination = nil
            via = []
            return
        }
        destination = last
        via = Array(new.dropFirst().dropLast())
    }

    /// The other airports the last change to the line's end could have meant, best first: the "Did you mean"
    /// chips (16.3 item 6). Never a city already on the line.
    public var didYouMean: [AirportID] {
        destination == nil ? [] : meant.filter { !stops.contains($0) }
    }

    /// A "Did you mean" chip: puts `city` where the stop just tapped (or the end just dragged) is. It is not a
    /// new step: Undo still goes back to before that change.
    public mutating func swapEnd(to city: AirportID) {
        let line = stops
        guard line.count >= 2, !line.contains(city) else { return }
        set(Array(line.dropLast()) + [city])
        tapMarks = []
    }

    public var canUndo: Bool { !undoSteps.isEmpty }

    /// Takes back the last change to the line, tapped or dragged; one step per call, back to the start alone.
    public mutating func undo() {
        guard let before = undoSteps.popLast() else { return }
        set(before)
        meant = []
        tapMarks = []
    }

    /// A double-tap zooms and never edits the line: it goes back to what it was before the first of the taps
    /// that made it (16.3 item 6). A selection the taps made stays.
    public mutating func doubleTapped() {
        guard let mark = tapMarks.first else { return }
        destination = mark.destination
        via = mark.via
        undoSteps = mark.undoSteps
        meant = mark.meant
        tapMarks = []
    }

    /// A pause since the last tap: what came before is no part of a double-tap.
    public mutating func forgetTaps() {
        tapMarks = []
    }

    /// Selects an airport, or with nil nothing, and drops any line. What a tap does with no plane to plan
    /// with; `tap` is the rest.
    public mutating func select(_ picked: AirportID?) {
        selected = picked
        dismissCard()
    }

    /// A line drawn and lifted (16.3 items 3 and 5). `alsoHere` are the other airports the finger may have
    /// meant at the end, offered as chips. A drag that leaves the line as it was is no step.
    public mutating func finish(_ plan: RouteDrawing<AirportID>.Plan, alsoHere: [AirportID] = []) {
        let before = stops.isEmpty ? [plan.from] : stops
        if before != plan.stops { undoSteps.append(before) }
        selected = plan.from
        destination = plan.to
        via = plan.via
        meant = alsoHere.isEmpty ? [] : [plan.to] + alsoHere
        tapMarks = []
    }

    /// The stops go with the card: nothing of the line stays lit, and nothing of it can be undone.
    public mutating func dismissCard() {
        destination = nil
        via = []
        meant = []
        undoSteps = []
        tapMarks = []
    }

    // MARK: The plane

    /// The chosen plane while it is idle, or else the oldest idle one; nil if none is.
    public func plane(in state: GameState) -> PlaneID? {
        let idle = state.idlePlanes
        return chosen.flatMap { idle.contains($0) ? $0 : nil } ?? idle.first
    }

    /// The next idle plane in purchase order, round to the first.
    public mutating func changePlane(in state: GameState) {
        let idle = state.idlePlanes
        guard let current = plane(in: state), let index = idle.firstIndex(of: current) else { return }
        chosen = idle[(index + 1) % idle.count]
    }

    /// Takes this plane to plan with, while it is idle.
    mutating func choosePlane(_ id: PlaneID) {
        chosen = id
    }

    /// The airport a route may be drawn from now; nil if no drag draws.
    public func drawableAirport(in state: GameState, workshopUp: Bool) -> AirportID? {
        workshopUp || plane(in: state) == nil ? nil : selected
    }

    /// Why nothing can be drawn from the selected airport; nil if something can.
    public func message(in state: GameState) -> String? {
        selected != nil && plane(in: state) == nil ? "All your planes are flying. Buy one in the workshop." : nil
    }

    /// The command that would open the line the card is for; nil without one.
    public func routeCommand(in state: GameState) -> Command? {
        guard destination != nil, let plane = plane(in: state) else { return nil }
        return .createRoute(stops: stops, planes: [plane])
    }

    /// The command that would open the route from the selected airport to `destination`.
    public func command(to destination: AirportID, in state: GameState) -> Command? {
        guard let selected, let plane = plane(in: state) else { return nil }
        return .createRoute(stops: [selected, destination], planes: [plane])
    }

    // MARK: The light

    /// The stop the light is measured from (Systems Detail 16.2 item 7): the line's last good stop, the last
    /// one reached by legs the planning plane flies both ways. With no line, no plane or a line that makes
    /// no route, the selected airport. Nil with nothing selected.
    public func lightOrigin(in state: GameState, world: World) -> AirportID? {
        guard let selected else { return nil }
        let line = stops
        return line.isEmpty ? selected : line[goodIndex(in: state, world: world)]
    }

    /// Whether each leg of the line is flown both ways by the planning plane; nil without a line or a plane
    /// to judge it by.
    private func legsWork(in state: GameState, world: World) -> [Bool]? {
        let line = stops
        guard line.count >= 2, let plane = plane(in: state), let spec = state.fleet[plane]?.spec,
              let stats = DesignRules.stats(of: spec, in: world.planes), let type = world.planes.type(spec.type)
        else { return nil }
        let result = RouteRules.check(stops: line, stats: stats, engines: type.engines, world: world,
                                      wind: world.wind)
        return result.legs.count == line.count - 1 ? result.legs.map(\.works) : nil
    }

    /// The index in `stops` of the last good stop: the end of the legs that work, from the start; 0 without a
    /// line or a plane to judge it by.
    private func goodIndex(in state: GameState, world: World) -> Int {
        legsWork(in: state, world: world)?.prefix { $0 }.count ?? 0
    }

    private func lastLegFails(in state: GameState, world: World) -> Bool {
        legsWork(in: state, world: world)?.last == false
    }

    /// How far the planning plane reaches from the light's origin, or from `origin` while a stop is dragged
    /// (16.2 item 7), on each bearing (Systems Detail 4.4); empty without both.
    public func ringKm(in state: GameState, world: World, from origin: AirportID? = nil) -> [Double] {
        guard let airport = (origin ?? lightOrigin(in: state, world: world)).flatMap(world.airport),
              let id = plane(in: state),
              let spec = state.fleet[id]?.spec, let stats = DesignRules.stats(of: spec, in: world.planes)
        else { return [] }
        let takeoff = RunwayFactor.at(airport, for: stats)
        return RangeRing.windDistancesKm(around: airport.place,
                                         stillAirRangeKm: stats.rangeKm * takeoff.rangeFactor,
                                         cruiseKmh: stats.cruiseKmh, wind: world.wind)
    }
}
