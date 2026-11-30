import JBGeo
import JBRules
import JBWorld

/// Systems Detail 5.2. [tune]
private enum RouteTiming {
    /// Taxi, climb and approach, on top of the time in the air.
    static let extraBlockFh = 0.3
    static let groundFh = 0.5
}

extension Engine {
    /// Where the plane on `route` is at `simTime`. It is drawn from this, not simulated (Systems
    /// Detail 1.3). Within a block it moves evenly along the great circle, in the air at
    /// `cruiseKmh`, its design's. Nil if the world does not know a stop, or that is no speed.
    public static func planePosition(on route: Route, at simTime: FlightHours, cruiseKmh: Double,
                                     world: World) -> LatLon? {
        let places = route.stops.compactMap { world.airport($0)?.place }
        guard places.count == route.stops.count, places.count >= 2,
              cruiseKmh > 0, cruiseKmh.isFinite else { return nil }
        // Out and back: A→B→C→B→A. Each flight is followed by the time on the ground.
        let calls = places + places.reversed().dropFirst()
        let legs = zip(calls, calls.dropFirst()).map { from, to in
            let airFh = GreatCircle.distanceKm(from: from, to: to) / cruiseKmh
            return (from: from, to: to, blockFh: airFh + RouteTiming.extraBlockFh)
        }
        let rotationFh = legs.reduce(0) { $0 + $1.blockFh + RouteTiming.groundFh }
        var intoFh = max(0, simTime.value - route.openedAt.value).truncatingRemainder(dividingBy: rotationFh)
        for leg in legs {
            if intoFh < leg.blockFh {
                return GreatCircle.place(from: leg.from, to: leg.to, fraction: intoFh / leg.blockFh)
            }
            intoFh -= leg.blockFh
            if intoFh < RouteTiming.groundFh { return leg.to }
            intoFh -= RouteTiming.groundFh
        }
        return places.first
    }
}

extension GameState {
    /// The cruise of the design the route's plane was built to; nil without a plane the catalog
    /// knows.
    public func cruiseKmh(of route: Route, in world: World) -> Double? {
        guard let id = route.planes.first, let plane = fleet[id] else { return nil }
        return DesignRules.stats(of: plane.spec, in: world.planes)?.cruiseKmh
    }
}
