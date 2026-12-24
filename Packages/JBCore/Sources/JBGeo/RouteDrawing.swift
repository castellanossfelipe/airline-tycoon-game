import Foundation

/// A route being drawn with a finger, from the touch that begins it to the lift (Systems Detail
/// 16.1 item 9 and 16.3 item 3).
public struct RouteDrawing<ID: Hashable & Sendable>: Equatable, Sendable {
    /// What lifting on an airport asks for.
    public struct Plan: Equatable, Sendable {
        public var from: ID
        public var to: ID
        /// The stops between `from` and `to`, in order.
        public var via: [ID]

        public init(from: ID, to: ID, via: [ID] = []) {
            self.from = from
            self.to = to
            self.via = via
        }

        /// Every stop, in order.
        public var stops: [ID] { [from] + via + [to] }
    }

    /// A touch this close to the selected airport draws: a 44 pt target.
    public static var startRadiusPt: Double { 22 }
    /// The start target for a thumb, which hides what it aims at; the tap pick's radius. [tune]
    public static var thumbStartRadiusPt: Double { 30 }
    /// [tune]
    public static var snapRadiusPt: Double { 36 }
    /// This close to the start nothing snaps, so that lifting there cancels. [tune]
    public static var cancelRadiusPt: Double { 10 }
    /// A stop, the tip included, is grabbed within this distance of it. [tune]
    public static var stopGrabRadiusPt: Double { 30 }
    /// The end bar is grabbed within this distance of its middle. [tune]
    public static var endBarRadiusPt: Double { 22 }
    /// The end bar sits this far beyond the tip, and keeps this far from the screen edge. [tune]
    public static var endBarOffsetPt: Double { 44 }
    /// Toward the screen middle the end bar may be pulled in this far, never closer to the tip: just beyond
    /// the tip's own grab radius, so that it can still be taken. [tune]
    public static var endBarMinOffsetPt: Double { stopGrabRadiusPt + 4 }
    /// A leg is grabbed within this distance of its line. [tune]
    public static var legGrabRadiusPt: Double { 22 }
    /// ...and only this far or farther from both its stops. [tune]
    public static var legClearancePt: Double { 44 }
    /// A leg is tested as this many stretches of its great circle, whatever its length. [tune]
    public static var legSamples: Int { 32 }
    /// How much closer another airport must be to take the snap from the one held. [tune]
    public static var snapSwitchGainPt: Double { 6 }

    public let start: ID
    /// The airport the line holds on to.
    public private(set) var snap: ID?
    /// A line holds at most this many stops, the start included.
    public let maxStops: Int
    /// The new stop the pen would take but for `maxStops`.
    public private(set) var refused: ID?
    /// The line on the card when the touch began: the one an edit changes (S1.5d), and the one a fresh leg
    /// drawn from its start gives back when lifted on nothing, since one stray touch never wipes out a line.
    /// Empty when no card is up.
    private var cardLine: [ID] = []
    private var edit: Edit?

    private enum Edit: Equatable {
        /// The stop at that index moves, or comes out if dropped on a neighbour.
        case move(Int)
        /// A stop is added after the tip.
        case extend
        /// A stop is put between the stops at that index and the next.
        case insert(Int)
    }

    /// Where the finger last was.
    public private(set) var finger: ScreenPoint

    /// Nil if the touch is to turn the globe: it did not begin on the selected airport.
    public init?(touch: ScreenPoint, selected: ID?, among candidates: [PickCandidate<ID>],
                 camera: GlobeCamera, viewport: GlobeViewport, maxStops: Int = 6, keeping line: [ID] = []) {
        self.init(touch: touch, selected: selected, among: candidates, camera: camera, viewport: viewport,
                  startRadiusPt: Self.startRadiusPt, maxStops: maxStops, keeping: line)
    }

    /// The same, with the selected airport live within `startRadiusPt` of it.
    public init?(touch: ScreenPoint, selected: ID?, among candidates: [PickCandidate<ID>],
                 camera: GlobeCamera, viewport: GlobeViewport, startRadiusPt: Double,
                 maxStops: Int = 6, keeping line: [ID] = []) {
        guard let selected, let place = candidates.first(where: { $0.id == selected })?.place,
              let point = camera.screenPoint(of: place, in: viewport),
              hypot(point.x - touch.x, point.y - touch.y) <= startRadiusPt
        else { return nil }
        start = selected
        finger = touch
        self.maxStops = maxStops
        cardLine = line
    }

    /// A drawn line taken up by one of its handles (16.3 item 5): `target` is what the touch took. Nil if
    /// the line has fewer than two stops or the target is not on it.
    public init?(editing line: [ID], target: Target, touch: ScreenPoint, maxStops: Int = 6) {
        guard line.count >= 2, let first = line.first else { return nil }
        switch target {
        case .stop(let index): guard line.indices.contains(index), index > 0 else { return nil }; edit = .move(index)
        case .endBar: edit = .extend
        case .leg(let index): guard line.indices.contains(index + 1) else { return nil }; edit = .insert(index)
        }
        start = first
        cardLine = line
        self.maxStops = maxStops
        finger = touch
    }

    /// The finger is at `finger` now, or the globe has turned under it. True if the snap changed.
    /// This is the plain pick; the app draws with `steer`.
    public mutating func move(to finger: ScreenPoint, among candidates: [PickCandidate<ID>],
                              camera: GlobeCamera, viewport: GlobeViewport) -> Bool {
        self.finger = finger
        // The nearest airport, whatever its weight. While that is the start there is no snap, so
        // that lifting back on it cancels even with another airport close by.
        let unweighted = candidates.map { PickCandidate(id: $0.id, place: $0.place, weight: 1) }
        let nearest = GlobePick.pick(at: finger, among: unweighted, camera: camera, viewport: viewport,
                                     radiusPt: Self.snapRadiusPt)
        let new = nearest == start ? nil : nearest
        defer { snap = new }
        return new != snap
    }

    /// The line with the finger at `point`. Unlike `move`, the start never stands in a neighbour's
    /// way beyond the cancel zone, and the snap is held until another is clearly closer.
    public func steer(to point: ScreenPoint, among candidates: [PickCandidate<ID>], camera: GlobeCamera,
                      viewport: GlobeViewport) -> RouteDrawing {
        var line = self
        line.finger = point
        if edit != nil { return line.steeredEdit(to: point, among: candidates, camera: camera, viewport: viewport) }
        let startPoint = candidates.first { $0.id == start }
            .flatMap { camera.screenPoint(of: $0.place, in: viewport) }
        if let startPoint, hypot(startPoint.x - point.x, startPoint.y - point.y) <= Self.cancelRadiusPt {
            // Back on the start: nothing to lift on.
            line.snap = nil
            return line
        }
        let near = others(near: point, among: candidates, camera: camera, viewport: viewport)
        if let held = near.first(where: { $0.id == snap }), let closest = near.first,
           closest.distance > held.distance - Self.snapSwitchGainPt {
            return line
        }
        line.snap = near.first?.id
        return line
    }

    /// The edit with the finger at `point`: the snap is the nearest city the edit may take, held until
    /// another is clearly closer.
    private func steeredEdit(to point: ScreenPoint, among candidates: [PickCandidate<ID>], camera: GlobeCamera,
                             viewport: GlobeViewport) -> RouteDrawing {
        var line = self
        let near = candidates.compactMap { candidate -> (id: ID, distance: Double)? in
            guard candidate.weight > 0, allowsSnap(candidate.id),
                  let drawn = camera.screenPoint(of: candidate.place, in: viewport)
            else { return nil }
            let distance = hypot(drawn.x - point.x, drawn.y - point.y)
            return distance <= Self.snapRadiusPt ? (candidate.id, distance) : nil
        }
        .sorted { $0.distance < $1.distance }
        if let held = near.first(where: { $0.id == snap }), let closest = near.first,
           closest.distance > held.distance - Self.snapSwitchGainPt {
            return line
        }
        // A line that holds `maxStops` takes no new stop: the chip says so, and lifting changes nothing.
        if cardLine.count >= maxStops, adds {
            line.refused = near.first?.id
            line.snap = nil
            return line
        }
        line.refused = nil
        line.snap = near.first?.id
        return line
    }

    /// Whether the edit puts a new stop in rather than moving one.
    private var adds: Bool {
        switch edit {
        case .extend, .insert: true
        case .move, nil: false
        }
    }

    /// No city twice (5.1): a city already on the line is never a snap.
    /// The exception: a stop being moved may be dropped on a neighbour, which takes it out.
    private func allowsSnap(_ city: ID) -> Bool { !cardLine.contains(city) || neighbours.contains(city) }

    /// The stops either side of the one being moved.
    private var neighbours: [ID] {
        guard case .move(let index) = edit else { return [] }
        return [cardLine[safe: index - 1], cardLine[safe: index + 1]].compactMap { $0 }
    }

    /// The plan for these stops, or nil with fewer than two.
    private static func plan(_ stops: [ID]) -> Plan? {
        guard stops.count >= 2, let first = stops.first, let last = stops.last else { return nil }
        return Plan(from: first, to: last, via: Array(stops.dropFirst().dropLast()))
    }

    /// The stops an edit gives with the current snap: the line as it was if there is none.
    private func editedStops(_ edit: Edit) -> [ID] {
        guard let snap else { return cardLine }
        var stops = cardLine
        switch edit {
        case .extend: stops.append(snap)
        case .insert(let index): stops.insert(snap, at: index + 1)
        case .move(let index):
            if neighbours.contains(snap) { stops.remove(at: index) } else { stops[index] = snap }
        }
        return stops
    }

    /// What lifting gives for an edit.
    private func liftEdit(_ edit: Edit) -> Plan? { Self.plan(editedStops(edit)) }

    /// The other airports a finger lifted at `point` may have meant, nearest first: neither the
    /// start nor the snap.
    public func alternatives(at point: ScreenPoint, among candidates: [PickCandidate<ID>], camera: GlobeCamera,
                             viewport: GlobeViewport, limit: Int = 3) -> [ID] {
        // The chips re-aim the end of the line: no other edit offers them.
        switch edit {
        case .insert: return []
        case .move(let index) where index != cardLine.count - 1: return []
        case .move, .extend, nil: break
        }
        let near = others(near: point, among: candidates, camera: camera, viewport: viewport)
        return Array(near.map(\.id).filter { $0 != snap && !cardLine.contains($0) }
            .prefix(max(0, limit)))
    }

    /// The airports other than the start within the snap radius, nearest first. One of weight zero
    /// is skipped; other weights count for nothing.
    private func others(near point: ScreenPoint, among candidates: [PickCandidate<ID>], camera: GlobeCamera,
                        viewport: GlobeViewport) -> [(id: ID, distance: Double)] {
        candidates.compactMap { candidate -> (id: ID, distance: Double)? in
            guard candidate.id != start, candidate.weight > 0,
                  let drawn = camera.screenPoint(of: candidate.place, in: viewport)
            else { return nil }
            let distance = hypot(drawn.x - point.x, drawn.y - point.y)
            return distance <= Self.snapRadiusPt ? (candidate.id, distance) : nil
        }
        .sorted { $0.distance < $1.distance }
    }

    /// What the pen draws: the stops it goes through, and where the finger bends it.
    public struct Drawn: Equatable, Sendable {
        public var stops: [ID]
        /// The pen runs through the finger after the stop at this index (and on to the next), if the
        /// finger holds no snap.
        public var fingerAfter: Int?
        /// Where the snapped city is in `stops`, if the finger holds one.
        public var snapIndex: Int?

        public init(stops: [ID], fingerAfter: Int?, snapIndex: Int? = nil) {
            self.stops = stops
            self.fingerAfter = fingerAfter
            self.snapIndex = snapIndex
        }
    }

    /// The line to draw now (16.3 item 5): a leg bends through the finger, a moved stop leaves its
    /// place for the finger, and a line drawn afresh runs from the start to the finger.
    public var drawn: Drawn {
        guard let edit else {
            var stops = [start]
            if let snap { stops.append(snap) }
            return Drawn(stops: stops, fingerAfter: snap == nil ? stops.count - 1 : nil,
                         snapIndex: snap == nil ? nil : stops.count - 1)
        }
        if let snap {
            // No city twice, so the snapped one is found by name, wherever the edit put it.
            let stops = editedStops(edit)
            return Drawn(stops: stops, fingerAfter: nil, snapIndex: stops.firstIndex(of: snap))
        }
        switch edit {
        case .extend: return Drawn(stops: cardLine, fingerAfter: cardLine.count - 1)
        case .insert(let index): return Drawn(stops: cardLine, fingerAfter: index)
        case .move(let index):
            var stops = cardLine
            stops.remove(at: index)
            return Drawn(stops: stops, fingerAfter: index - 1)
        }
    }

    /// The stop the light is measured from while this is dragged (Systems Detail 16.2 item 7): the stop
    /// before a stop being moved, the stop at the start of a leg being dragged, the tip for the end bar, the
    /// start of a line drawn afresh.
    public var lightStop: ID {
        switch edit {
        case .move(let index): cardLine[Swift.max(0, index - 1)]
        case .insert(let index): cardLine[index]
        case .extend: cardLine[cardLine.count - 1]
        case nil: start
        }
    }

    /// Whether lifting now changes the line it was taken from. False for a spring back, a refusal and a
    /// cancel; true for a line drawn afresh that reaches a city.
    public var changesLine: Bool {
        guard let plan = lift() else { return false }
        return plan.stops != cardLine
    }

    /// Nil if a fresh leg was lifted with no snap and there was no line to keep, which cancels.
    public func lift() -> Plan? {
        if let edit { return liftEdit(edit) }
        guard let snap else { return Self.plan(cardLine) }
        return Plan(from: start, to: snap)
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
