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

    /// What holding the finger still asks for.
    public enum Pin: Equatable, Sendable {
        case none
        case pinned(ID)
        /// The line holds `maxStops` already: no pin.
        case refused(ID)
    }

    /// How long a finger holds one snap to pin it as a stop, in seconds. [tune]
    public static var dwellSeconds: Double { 0.35 }

    /// A touch this close to the selected airport draws: a 44 pt target.
    public static var startRadiusPt: Double { 22 }
    /// The start target for a thumb, which hides what it aims at; the tap pick's radius. [tune]
    public static var thumbStartRadiusPt: Double { 30 }
    /// [tune]
    public static var snapRadiusPt: Double { 36 }
    /// This close to the start nothing snaps, so that lifting there cancels. [tune]
    public static var cancelRadiusPt: Double { 10 }
    /// How much closer another airport must be to take the snap from the one held. [tune]
    public static var snapSwitchGainPt: Double { 6 }

    public let start: ID
    /// The airport the line holds on to.
    public private(set) var snap: ID?
    /// The stops pinned after the start, in order.
    public private(set) var pinned: [ID] = []
    /// A line holds at most this many stops, the start included.
    public let maxStops: Int
    /// Where the finger last was.
    public private(set) var finger: ScreenPoint

    /// Nil if the touch is to turn the globe: it did not begin on the selected airport.
    public init?(touch: ScreenPoint, selected: ID?, among candidates: [PickCandidate<ID>],
                 camera: GlobeCamera, viewport: GlobeViewport, maxStops: Int = 6) {
        self.init(touch: touch, selected: selected, among: candidates, camera: camera, viewport: viewport,
                  startRadiusPt: Self.startRadiusPt, maxStops: maxStops)
    }

    /// The same, with the selected airport live within `startRadiusPt` of it.
    public init?(touch: ScreenPoint, selected: ID?, among candidates: [PickCandidate<ID>],
                 camera: GlobeCamera, viewport: GlobeViewport, startRadiusPt: Double,
                 maxStops: Int = 6) {
        guard let selected, let place = candidates.first(where: { $0.id == selected })?.place,
              let point = camera.screenPoint(of: place, in: viewport),
              hypot(point.x - touch.x, point.y - touch.y) <= startRadiusPt
        else { return nil }
        start = selected
        finger = touch
        self.maxStops = maxStops
    }

    /// A line already drawn from `start` to `tip`, taken up again by its far end: it starts holding
    /// the tip, so lifting without moving gives the same plan. Nil unless the touch is within
    /// `radiusPt` of the tip on screen, or if the tip is the start or not on the visible side.
    public init?(grabbing touch: ScreenPoint, tip: ID, from start: ID, pinned: [ID] = [], among candidates: [PickCandidate<ID>],
                 camera: GlobeCamera, viewport: GlobeViewport, radiusPt: Double, maxStops: Int = 6) {
        guard tip != start, let place = candidates.first(where: { $0.id == tip })?.place,
              let point = camera.screenPoint(of: place, in: viewport),
              hypot(point.x - touch.x, point.y - touch.y) <= radiusPt
        else { return nil }
        self.start = start
        self.maxStops = maxStops
        self.pinned = pinned
        snap = tip
        finger = touch
    }

    /// The finger has held the current snap for `seconds`.
    public mutating func hold(for seconds: Double) -> Pin { .none }

    /// The finger is at `finger` now, or the globe has turned under it. True if the snap changed.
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
        let startPoint = candidates.first { $0.id == start }
            .flatMap { camera.screenPoint(of: $0.place, in: viewport) }
        if let startPoint, hypot(startPoint.x - point.x, startPoint.y - point.y) <= Self.cancelRadiusPt {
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

    /// The other airports a finger lifted at `point` may have meant, nearest first: neither the
    /// start nor the snap.
    public func alternatives(at point: ScreenPoint, among candidates: [PickCandidate<ID>], camera: GlobeCamera,
                             viewport: GlobeViewport, limit: Int = 3) -> [ID] {
        let near = others(near: point, among: candidates, camera: camera, viewport: viewport)
        return Array(near.map(\.id).filter { $0 != snap }.prefix(max(0, limit)))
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

    /// Nil if the finger was lifted with no snap, which cancels.
    public func lift() -> Plan? {
        snap.map { Plan(from: start, to: $0) }
    }
}
