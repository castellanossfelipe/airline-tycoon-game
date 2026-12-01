import Foundation

/// A rectangle on the screen, in points.
public struct ScreenRect: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public func contains(_ point: ScreenPoint) -> Bool {
        point.x >= x && point.x <= x + width && point.y >= y && point.y <= y + height
    }
}

/// The round face of the globe on the screen.
public struct ScreenDisc: Codable, Equatable, Sendable {
    public var centre: ScreenPoint
    public var radius: Double

    public init(centre: ScreenPoint, radius: Double) {
        self.centre = centre
        self.radius = radius
    }
}

/// Where the handles of a drawn line are and which one a touch takes (Systems Detail 16.3 item 5).
extension RouteDrawing {
    /// Where the end bar sits, or nil if there is no room or the line holds `maxStops` already.
    public static func endBar(tip: ScreenPoint, direction: ScreenPoint?, disc: ScreenDisc, card: ScreenRect?,
                              screen: ScreenRect, stopCount: Int, maxStops: Int) -> ScreenPoint? {
        guard stopCount < maxStops else { return nil }
        let edge = ScreenRect(x: screen.x + endBarOffsetPt, y: screen.y + endBarOffsetPt,
                              width: screen.width - 2 * endBarOffsetPt, height: screen.height - 2 * endBarOffsetPt)
        /// A spot is free on the globe, in from the screen edge and not under the card.
        func isFree(_ spot: ScreenPoint) -> Bool {
            hypot(spot.x - disc.centre.x, spot.y - disc.centre.y) <= disc.radius
                && edge.contains(spot) && !(card?.contains(spot) ?? false)
        }
        func spot(_ unit: ScreenPoint, _ length: Double) -> ScreenPoint {
            ScreenPoint(x: tip.x + unit.x * length, y: tip.y + unit.y * length)
        }
        func unit(_ vector: ScreenPoint) -> ScreenPoint? {
            let length = hypot(vector.x, vector.y)
            return length > 0 ? ScreenPoint(x: vector.x / length, y: vector.y / length) : nil
        }
        // Straight on, along the tip's tangent, if its end is free.
        if let direction = direction.flatMap(unit), isFree(spot(direction, endBarOffsetPt)) {
            return spot(direction, endBarOffsetPt)
        }
        // Otherwise toward the screen middle, pulled in while its end is not free.
        guard let inward = unit(ScreenPoint(x: screen.x + screen.width / 2 - tip.x,
                                            y: screen.y + screen.height / 2 - tip.y))
        else { return nil }
        return stride(from: endBarOffsetPt, through: endBarMinOffsetPt, by: -2)
            .map { spot(inward, $0) }.first(where: isFree)
    }

    /// The way the last leg is heading at its far end, on screen: a unit vector. Nil if either end is on
    /// the far side of the globe.
    public static func tipDirection(from: LatLon, to: LatLon, camera: GlobeCamera,
                                    viewport: GlobeViewport) -> ScreenPoint? {
        // A point a fixed fraction of the leg before the tip: the tangent is the way from it to the tip.
        let before = GreatCircle.place(from: from, to: to, fraction: 1 - tangentFraction)
        guard let tip = camera.screenPoint(of: to, in: viewport),
              let earlier = camera.screenPoint(of: before, in: viewport),
              camera.screenPoint(of: from, in: viewport) != nil
        else { return nil }
        let dx = tip.x - earlier.x
        let dy = tip.y - earlier.y
        let length = hypot(dx, dy)
        guard length > 0 else { return nil }
        return ScreenPoint(x: dx / length, y: dy / length)
    }

    /// How far back along a leg, as a fraction of it, the tangent at its end is measured.
    private static var tangentFraction: Double { 0.01 }
}

extension RouteDrawing {
    /// What a touch on a drawn line takes hold of.
    public enum Target: Equatable, Sendable {
        /// The stop at that index of the line. Never the start (index 0).
        case stop(Int)
        case endBar
        /// The leg from the stop at that index to the next.
        case leg(Int)
    }

    /// Which handle a touch takes, or nil if it is to turn the globe. A stop wins over the end bar, and
    /// that over a leg; within a kind the nearest wins. `stops` and `legs` hold screen points, nil
    /// where a place is on the far side.
    public static func target(at touch: ScreenPoint, stops: [ScreenPoint?], endBar: ScreenPoint?,
                              legs: [[ScreenPoint?]]) -> Target? {
        func distance(_ a: ScreenPoint, _ b: ScreenPoint) -> Double { hypot(a.x - b.x, a.y - b.y) }
        // The start (index 0) is never a handle: a touch on it draws a new leg.
        let nearestStop = stops.enumerated().dropFirst().compactMap { index, point -> (Int, Double)? in
            guard let point else { return nil }
            let gap = distance(point, touch)
            return gap <= stopGrabRadiusPt ? (index, gap) : nil
        }.min { $0.1 < $1.1 }
        if let nearestStop { return .stop(nearestStop.0) }
        if let endBar, distance(endBar, touch) <= endBarRadiusPt { return .endBar }
        let nearestLeg = legs.enumerated().compactMap { index, line -> (Int, Double)? in
            // Only away from both of its stops.
            for stop in [stops[safe: index], stops[safe: index + 1]].compactMap({ $0 ?? nil })
            where distance(stop, touch) < legClearancePt {
                return nil
            }
            guard let gap = distanceToLine(line, from: touch), gap <= legGrabRadiusPt else { return nil }
            return (index, gap)
        }.min { $0.1 < $1.1 }
        return nearestLeg.map { .leg($0.0) }
    }

    /// The distance from `touch` to the nearest stretch of the drawn line, counting only stretches whose
    /// two ends are both on the visible side.
    private static func distanceToLine(_ line: [ScreenPoint?], from touch: ScreenPoint) -> Double? {
        var best: Double?
        for (a, b) in zip(line, line.dropFirst()) {
            guard let a, let b else { continue }
            let dx = b.x - a.x
            let dy = b.y - a.y
            let squared = dx * dx + dy * dy
            let along = squared == 0 ? 0 : max(0, min(1, ((touch.x - a.x) * dx + (touch.y - a.y) * dy) / squared))
            let gap = hypot(a.x + along * dx - touch.x, a.y + along * dy - touch.y)
            best = min(best ?? gap, gap)
        }
        return best
    }
}

extension RouteDrawing {
    /// A leg drawn on screen, as a fixed number of stretches along its great circle, so that the same
    /// view always gives the same line. Nil entries are on the far side of the globe.
    public static func legLine(from: LatLon, to: LatLon, camera: GlobeCamera,
                               viewport: GlobeViewport) -> [ScreenPoint?] {
        (0...legSamples).map { index in
            let place = switch index {
            case 0: from
            case legSamples: to
            default: GreatCircle.place(from: from, to: to, fraction: Double(index) / Double(legSamples))
            }
            return camera.screenPoint(of: place, in: viewport)
        }
    }
}

extension RouteDrawing {
    /// Every handle of a drawn line on the screen, worked out once for the renderer and for the touch.
    public struct Handles: Equatable, Sendable {
        /// Each stop of the line; nil on the far side.
        public var stops: [ScreenPoint?]
        /// The end bar's middle, or nil if it is not offered.
        public var endBar: ScreenPoint?
        /// The way the stub runs from the tip to the bar, a unit vector.
        public var endBarDirection: ScreenPoint?
        /// Each leg, as `legSamples + 1` points.
        public var legs: [[ScreenPoint?]]

        /// What a touch takes hold of, or nil to turn the globe.
        public func target(at touch: ScreenPoint) -> Target? {
            RouteDrawing.target(at: touch, stops: stops, endBar: endBar, legs: legs)
        }
    }

    /// The handles of a line through `places`. `card` is where the route card covers the screen.
    public static func handles(of places: [LatLon], camera: GlobeCamera, viewport: GlobeViewport,
                               card: ScreenRect?, maxStops: Int) -> Handles {
        let stops = places.map { camera.screenPoint(of: $0, in: viewport) }
        let legs = zip(places, places.dropFirst()).map {
            legLine(from: $0, to: $1, camera: camera, viewport: viewport)
        }
        var bar: ScreenPoint?
        var direction: ScreenPoint?
        if places.count >= 2, let tip = stops.last ?? nil {
            // Straight on along the tangent where there is one; else toward the middle (`endBar`).
            let tangent = tipDirection(from: places[places.count - 2], to: places[places.count - 1],
                                       camera: camera, viewport: viewport)
            bar = endBar(tip: tip, direction: tangent,
                         disc: ScreenDisc(centre: ScreenPoint(x: viewport.width / 2, y: viewport.height / 2),
                                          radius: viewport.globeRadius * camera.zoom),
                         card: card, screen: ScreenRect(x: 0, y: 0, width: viewport.width, height: viewport.height),
                         stopCount: places.count, maxStops: maxStops)
            // The way the stub runs from the tip to the bar: what the renderer draws along.
            if let bar {
                let length = hypot(bar.x - tip.x, bar.y - tip.y)
                direction = length > 0 ? ScreenPoint(x: (bar.x - tip.x) / length, y: (bar.y - tip.y) / length) : nil
            }
        }
        return Handles(stops: stops, endBar: bar, endBarDirection: direction, legs: legs)
    }
}
