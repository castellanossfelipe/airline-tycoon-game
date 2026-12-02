import JBGeo
import JBSim
import JBWorld
import Testing

// Steering over the built airports.

/// From New York with the whole globe in view on an iPhone 13, Washington lies behind
/// Philadelphia on nearly the same bearing.
@Test func philadelphiaIsSnapOrAlternativeAtWholeGlobe() throws {
    let world = try builtWorld()
    let newYork = AirportID("KLGA"), philadelphia = AirportID("KPHL")
    let viewport = GlobeViewport(width: 390, height: 844, globeRadius: 187)
    let place = try #require(world.airport(newYork)).place
    let camera = GlobeCamera(centre: place)
    let candidates = world.allAirports.map { PickCandidate(id: $0.id, place: $0.place, weight: 1) }
    let start = try #require(camera.screenPoint(of: place, in: viewport))
    let drawing = try #require(RouteDrawing(
        touch: start, selected: newYork, among: candidates, camera: camera, viewport: viewport,
        startRadiusPt: RouteDrawing<AirportID>.thumbStartRadiusPt))
    // 12 points south-west.
    let finger = ScreenPoint(x: start.x - 12 / 2.0.squareRoot(), y: start.y + 12 / 2.0.squareRoot())
    let now = drawing.steer(to: finger, among: candidates, camera: camera, viewport: viewport)
    let offered = now.alternatives(at: finger, among: candidates, camera: camera, viewport: viewport)
    #expect(now.snap == philadelphia || offered.contains(philadelphia))
}
