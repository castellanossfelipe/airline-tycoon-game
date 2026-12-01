import Foundation
import JBGeo
import Testing

// The designer's phone test of S1.5, 30 Nov 2026: a bigger start target, and steering that can
// snap a near neighbour.

private let viewport = GlobeViewport(width: 390, height: 844, globeRadius: 187)
private let camera = GlobeCamera(centre: LatLon(latDeg: 0, lonDeg: 0))

/// A screen point that far from the middle, in points.
private func at(_ x: Double, _ y: Double = 0) -> ScreenPoint {
    ScreenPoint(x: viewport.width / 2 + x, y: viewport.height / 2 + y)
}

/// An airport drawn that far from the middle.
private func airport(_ id: String, _ x: Double, _ y: Double = 0) throws -> PickCandidate<String> {
    PickCandidate(id: id, place: try #require(camera.place(at: at(x, y), in: viewport)), weight: 1)
}

private func thumbDrawing(from touch: ScreenPoint) throws -> RouteDrawing<String>? {
    RouteDrawing(touch: touch, selected: "start", among: [try airport("start", 0)], camera: camera,
                 viewport: viewport, startRadiusPt: RouteDrawing<String>.thumbStartRadiusPt)
}

@Test(arguments: [at(-29), at(0, 29)])
func thumbRadiusStartsPenAt30Points(touch: ScreenPoint) throws {
    #expect(try thumbDrawing(from: touch) != nil)
}

@Test(arguments: [at(-31), at(0, 31)])
func thumbRadiusRefusesAt31Points(touch: ScreenPoint) throws {
    #expect(try thumbDrawing(from: touch) == nil)
}

@Test func defaultRadiusStillRefusesAt23Points() throws {
    #expect(RouteDrawing(touch: at(23), selected: "start", among: [try airport("start", 0)], camera: camera,
                         viewport: viewport) == nil)
}

// Steering.

private func line(among candidates: [PickCandidate<String>]) throws -> RouteDrawing<String> {
    try #require(RouteDrawing(touch: at(0), selected: "start", among: candidates, camera: camera,
                              viewport: viewport))
}

/// The line after the finger has been at each of these places in turn.
private func steered(_ fingers: [ScreenPoint], among others: [PickCandidate<String>]) throws
    -> RouteDrawing<String> {
    let candidates = [try airport("start", 0)] + others
    return fingers.reduce(try line(among: candidates)) { drawing, finger in
        drawing.steer(to: finger, among: candidates, camera: camera, viewport: viewport)
    }
}

@Test func steerSnapsNothingInsideCancelZone() throws {
    let near = [try airport("near", 4.5)]
    #expect(try steered([at(8)], among: near).snap == nil)
    // And lets go of a snap it had.
    #expect(try steered([at(20), at(0, 8)], among: near).snap == nil)
}

/// New York and Philadelphia at their own places, with the whole globe in view: 4.5 points apart.
@Test func steerSnapsNeighbourJustOutsideCancelZone() throws {
    let newYork = LatLon(latDeg: 40.777199, lonDeg: -73.872597)
    let philadelphia = LatLon(latDeg: 39.871899, lonDeg: -75.241096)
    let view = GlobeCamera(centre: newYork)
    let candidates = [PickCandidate(id: "KLGA", place: newYork, weight: 1),
                      PickCandidate(id: "KPHL", place: philadelphia, weight: 1)]
    let start = try #require(view.screenPoint(of: newYork, in: viewport))
    let neighbour = try #require(view.screenPoint(of: philadelphia, in: viewport))
    let apart = hypot(neighbour.x - start.x, neighbour.y - start.y)
    #expect(abs(apart - 4.5) < 0.1)
    let finger = ScreenPoint(x: start.x + (neighbour.x - start.x) * 12 / apart,
                             y: start.y + (neighbour.y - start.y) * 12 / apart)
    let drawing = try #require(RouteDrawing(touch: start, selected: "KLGA", among: candidates, camera: view,
                                            viewport: viewport))
    let now = drawing.steer(to: finger, among: candidates, camera: view, viewport: viewport)
    #expect(now.snap == "KPHL")
    #expect(now.finger == finger)
}

@Test(arguments: [at(0), at(3), at(11), at(30), at(-36), at(0, 40), at(200)])
func steerNeverSnapsToTheStart(finger: ScreenPoint) throws {
    #expect(try steered([finger], among: [try airport("near", 5)]).snap != "start")
}

/// The finger goes to the first airport, then onto the second.
@Test(arguments: [(105.0, "first"), (107.0, "second")])
func steerKeepsSnapUntilAnotherIsSixPointsCloser(second: Double, snap: String) throws {
    let others = [try airport("first", 100), try airport("second", second)]
    #expect(try steered([at(100), at(second)], among: others).snap == snap)
}

@Test func aSnapMoreThan36PointsAwayIsNotKept() throws {
    let others = [try airport("first", 100), try airport("second", 170)]
    #expect(try steered([at(100), at(137)], among: others).snap == "second")
    #expect(try steered([at(100), at(0, 137)], among: others).snap == nil)
}

@Test func steerSkipsZeroWeightAirports() throws {
    var none = try airport("none", 100)
    none.weight = 0
    #expect(try steered([at(100)], among: [none, try airport("other", 130)]).snap == "other")
    #expect(try steered([at(100)], among: [none]).snap == nil)
}

private func alternatives(at finger: ScreenPoint, among others: [PickCandidate<String>]) throws -> [String] {
    let candidates = [try airport("start", 0)] + others
    return try steered([finger], among: others)
        .alternatives(at: finger, among: candidates, camera: camera, viewport: viewport)
}

@Test func alternativesListsNearbyExcludingStartAndSnap() throws {
    let others = [try airport("snap", 20), try airport("also", 40), try airport("away", 100)]
    #expect(try alternatives(at: at(20), among: others) == ["also"])
}

@Test func alternativesAreNearestFirstAndCappedAtThree() throws {
    let others = [try airport("fourth", 100, 25), try airport("second", 100, -10), try airport("snap", 100),
                  try airport("third", 120), try airport("first", 95)]
    #expect(try alternatives(at: at(100), among: others) == ["first", "second", "third"])
}

@Test func alternativesIsEmptyWhenNothingIsNear() throws {
    #expect(try alternatives(at: at(100), among: [try airport("snap", 100), try airport("away", 160)]) == [])
}
