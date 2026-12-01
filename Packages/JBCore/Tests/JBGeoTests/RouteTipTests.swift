import Foundation
import JBGeo
import Testing

// Taking up a drawn line again by its far end (S1.5b).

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

/// The start at the middle, and the tip of its line 100 points to the right.
private func ends() throws -> [PickCandidate<String>] {
    [try airport("A", 0), try airport("B", 100)]
}

private func grab(_ touch: ScreenPoint, tip: String = "B", among candidates: [PickCandidate<String>])
    -> RouteDrawing<String>? {
    RouteDrawing(grabbing: touch, tip: tip, from: "A", among: candidates, camera: camera, viewport: viewport,
                 radiusPt: 30)
}

@Test func grabbingTheTipStartsALineFromTheStartHoldingTheTip() throws {
    let line = try #require(grab(at(100, 20), among: try ends()))
    #expect(line.start == "A")
    #expect(line.snap == "B")
    #expect(line.finger == at(100, 20))
}

@Test(arguments: [at(131), at(100, 31)])
func grabbingTheTipRefusesBeyondTheRadius(touch: ScreenPoint) throws {
    #expect(grab(touch, among: try ends()) == nil)
}

@Test func grabbingTheTipRefusesWhenTheTipIsTheStart() throws {
    #expect(grab(at(0), tip: "A", among: try ends()) == nil)
}

@Test func grabbingTheTipRefusesWhenTheTipIsOnTheFarSide() throws {
    let behind = [try airport("A", 0), PickCandidate(id: "B", place: LatLon(latDeg: 0, lonDeg: 180), weight: 1)]
    #expect(grab(at(0), among: behind) == nil)
}

/// The line after the finger has been at each of these places in turn, the tip grabbed at its dot.
private func steered(_ fingers: [ScreenPoint], among candidates: [PickCandidate<String>]) throws
    -> RouteDrawing<String> {
    fingers.reduce(try #require(grab(at(100), among: candidates))) { line, finger in
        line.steer(to: finger, among: candidates, camera: camera, viewport: viewport)
    }
}

@Test func liftingAGrabbedTipWithoutMovingGivesTheSamePlan() throws {
    #expect(try steered([], among: try ends()).lift() == RouteDrawing.Plan(from: "A", to: "B"))
}

@Test func steeringAGrabbedTipOntoAnotherAirportReaims() throws {
    let candidates = try ends() + [try airport("C", 0, 120)]
    #expect(try steered([at(0, 120)], among: candidates).lift() == RouteDrawing.Plan(from: "A", to: "C"))
}

@Test func steeringAGrabbedTipBackToTheStartCancels() throws {
    #expect(try steered([at(8)], among: try ends()).lift() == nil)
}

/// The finger goes from B onto C, that many points further on.
@Test(arguments: [(105.0, "B"), (107.0, "C")])
func aGrabbedTipHoldsUntilAnotherIsSixPointsCloser(other: Double, snap: String) throws {
    let candidates = try ends() + [try airport("C", other)]
    #expect(try steered([at(other)], among: candidates).snap == snap)
}
