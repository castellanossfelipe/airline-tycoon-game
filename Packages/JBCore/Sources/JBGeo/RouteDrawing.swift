import Foundation

/// A route being drawn with a finger, from the touch that begins it to the lift (Systems Detail
/// 16.1 item 9 and 16.3 item 3).
public struct RouteDrawing<ID: Hashable & Sendable>: Equatable, Sendable {
    /// What lifting on an airport asks for.
    public struct Plan: Equatable, Sendable {
        public var from: ID
        public var to: ID

        public init(from: ID, to: ID) {
            self.from = from
            self.to = to
        }
    }

    /// A touch this close to the selected airport draws: a 44 pt target.
    public static var startRadiusPt: Double { 22 }
    /// The start target for a thumb, which hides what it aims at; the tap pick's radius. [tune]
    public static var thumbStartRadiusPt: Double { 30 }
    /// [tune]
    public static var snapRadiusPt: Double { 36 }

    public let start: ID
    /// The airport the line holds on to.
    public private(set) var snap: ID?
    /// Where the finger last was.
    public private(set) var finger: ScreenPoint

    /// Nil if the touch is to turn the globe: it did not begin on the selected airport.
    public init?(touch: ScreenPoint, selected: ID?, among candidates: [PickCandidate<ID>],
                 camera: GlobeCamera, viewport: GlobeViewport) {
        self.init(touch: touch, selected: selected, among: candidates, camera: camera, viewport: viewport,
                  startRadiusPt: Self.startRadiusPt)
    }

    /// The same, with the selected airport live within `startRadiusPt` of it.
    public init?(touch: ScreenPoint, selected: ID?, among candidates: [PickCandidate<ID>],
                 camera: GlobeCamera, viewport: GlobeViewport, startRadiusPt: Double) {
        guard let selected, let place = candidates.first(where: { $0.id == selected })?.place,
              let point = camera.screenPoint(of: place, in: viewport),
              hypot(point.x - touch.x, point.y - touch.y) <= startRadiusPt
        else { return nil }
        start = selected
        finger = touch
    }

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

    /// Nil if the finger was lifted with no snap, which cancels.
    public func lift() -> Plan? {
        snap.map { Plan(from: start, to: $0) }
    }
}
