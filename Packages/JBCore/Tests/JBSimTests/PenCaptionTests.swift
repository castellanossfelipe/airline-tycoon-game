import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

/// On the equator, 2,224 km, with a field a third of the way along: the line leaves the band twice,
/// for a short stretch and then a long one.
@Test func bandCaptionSitsAtMidpointOfWorstStretch() throws {
    func field(_ id: String, _ lonDeg: Double) -> Airport {
        Airport(id: AirportID(id), city: id, name: id, tags: [], latDeg: 0, lonDeg: lonDeg, elevationFt: 0)
    }
    let world = World(airports: [field("WEST", 0), field("MIDL", 7), field("EAST", 20)],
                      planes: try builtPlanes())
    let from = AirportID("WEST"), to = AirportID("EAST")
    guard case let .route(route) = Engine.preview(.createRoute(stops: [from, to], planes: [PlaneID("plane-1")]),
                                                  on: .newGame(), world: world) else {
        Issue.record("no preview")
        return
    }
    let stretches = try #require(route.legs.first).bandStretches
    try #require(stretches.count == 2)
    try #require(stretches[1].toKm - stretches[1].fromKm > stretches[0].toKm - stretches[0].fromKm)

    let caption = try #require(PenCaption.band(from: from, to: to, preview: route, world: world))
    let place = LatLon(latDeg: caption.lat, lonDeg: caption.lon)
    let start = try #require(world.airport(from)).place
    // On the great circle, here the equator, and half way along the longer stretch.
    #expect(abs(place.latDeg) < 1e-6)
    let alongKm = GreatCircle.distanceKm(from: start, to: place)
    #expect(abs(alongKm - (stretches[1].fromKm + stretches[1].toKm) / 2) < 1e-6)
    let minutes = Int((60 + route.worstBandMinutes).rounded(.up))
    #expect(caption.text == "\(minutes / 60) h \(minutes % 60) min from an airport")
}

@Test func aRouteInTheBandHasNoCaption() throws {
    let world = try builtWorld()
    let from = AirportID("KLGA"), to = AirportID("KPHL")
    guard case let .route(route) = Engine.preview(.createRoute(stops: [from, to], planes: [PlaneID("plane-1")]),
                                                  on: .newGame(), world: world) else {
        Issue.record("no preview")
        return
    }
    #expect(PenCaption.band(from: from, to: to, preview: route, world: world) == nil)
}
