import Foundation
import JBGeo
import Testing

// Systems Detail 16.1 item 9: near the rim or the screen edge the globe turns toward the finger.

/// At zoom 1 the globe's rim is 187 points from the middle, 8 inside the sides of the screen.
private let viewport = GlobeViewport(width: 390, height: 844, globeRadius: 187)

private func at(_ x: Double, _ y: Double = 0) -> ScreenPoint {
    ScreenPoint(x: viewport.width / 2 + x, y: viewport.height / 2 + y)
}

private func rate(_ finger: ScreenPoint, zoom: Double = 1) -> Double {
    EdgeTurn.degreesPerSecond(finger: finger, zoom: zoom, viewport: viewport)
}

@Test(arguments: [at(0), at(142), at(0, -142)])
func aFingerMoreThan44PointsInsideTheRimAndTheEdgeTurnsNothing(finger: ScreenPoint) {
    #expect(rate(finger) == 0)
}

@Test func theRateGrowsTowardTheRimAndNeverPasses60DegreesASecond() {
    #expect(abs(rate(at(165)) - 30) < 1e-9)  // half way into the zone
    #expect(rate(at(150)) < rate(at(170)))
    for x in [187.0, 190, 400] { #expect(rate(at(x)) == 60) }
}

/// Zoomed in, the rim is off the screen, so the screen's edge is what counts.
@Test(arguments: [ScreenPoint(x: 195, y: 0), ScreenPoint(x: 0, y: 422), ScreenPoint(x: 390, y: 422),
                  ScreenPoint(x: 195, y: 844)])
func theScreenEdgeTurnsTheGlobeToo(finger: ScreenPoint) {
    #expect(rate(finger, zoom: 8) == 60)
    #expect(rate(at(0), zoom: 8) == 0)
}

@Test(arguments: [at(170), at(-170), at(0, 170), at(0, -170), at(120, -120), at(-120, 120)])
func theGlobeTurnsTowardTheFinger(finger: ScreenPoint) throws {
    var camera = GlobeCamera(centre: LatLon(latDeg: 20, lonDeg: 30))
    let held = try #require(camera.place(at: finger, in: viewport))
    EdgeTurn.turn(&camera, finger: finger, in: viewport, seconds: 0.1)
    let now = try #require(camera.screenPoint(of: held, in: viewport))
    let middle = at(0)
    #expect(hypot(now.x - middle.x, now.y - middle.y) < hypot(finger.x - middle.x, finger.y - middle.y))
}

@Test func oneSecondAtTheRimTurns60Degrees() {
    var camera = GlobeCamera(centre: LatLon(latDeg: 0, lonDeg: 0))
    EdgeTurn.turn(&camera, finger: at(187), in: viewport, seconds: 1)
    #expect(abs(camera.centre.lonDeg - 60) < 1e-9)
    #expect(abs(camera.centre.latDeg) < 1e-9)
}

@Test(arguments: [(at(0, -187), 90.0), (at(0, 187), -90.0)])
func theCameraNeverTurnsPastAPole(finger: ScreenPoint, pole: Double) {
    var camera = GlobeCamera(centre: LatLon(latDeg: pole * 0.9, lonDeg: 10))
    for _ in 0..<10 { EdgeTurn.turn(&camera, finger: finger, in: viewport, seconds: 1) }
    #expect(camera.centre.latDeg == pole)
    #expect(camera.centre.lonDeg == 10)
}

@Test(arguments: [0.0, -1, .nan, .infinity])
func noTimeOrATimeThatIsNoneTurnsNothing(seconds: Double) {
    let start = GlobeCamera(centre: LatLon(latDeg: 0, lonDeg: 0))
    var camera = start
    EdgeTurn.turn(&camera, finger: at(187), in: viewport, seconds: seconds)
    #expect(camera == start)
}
