import Foundation
import JBGeo
import Testing

// Systems Detail 16.1 item 9 and 16.3 item 3.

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

private func airports() throws -> [PickCandidate<String>] {
    [try airport("start", 0), try airport("near", 10), try airport("far", 100), try airport("other", 100, 50)]
}

private func drawing(from touch: ScreenPoint, selected: String? = "start") throws -> RouteDrawing<String>? {
    RouteDrawing(touch: touch, selected: selected, among: try airports(), camera: camera, viewport: viewport)
}

@Test(arguments: [(at(-21), true), (at(0, 21), true), (at(-23), false), (at(0, -23), false)])
func aTouchDrawsOnlyWithin22PointsOfTheSelectedAirport(touch: ScreenPoint, draws: Bool) throws {
    #expect((try drawing(from: touch) != nil) == draws)
}

@Test func onlyTheSelectedAirportIsLive() throws {
    #expect(try drawing(from: at(100)) == nil)
}

@Test func withNothingSelectedNoTouchDraws() throws {
    #expect(try drawing(from: at(0), selected: nil) == nil)
}

@Test func aSelectedAirportOnTheFarSideCannotBeDrawnFrom() throws {
    let behind = [PickCandidate(id: "start", place: LatLon(latDeg: 0, lonDeg: 180), weight: 1)]
    #expect(RouteDrawing(touch: at(0), selected: "start", among: behind, camera: camera, viewport: viewport) == nil)
}

private func moved(to finger: ScreenPoint, weights: [String: Double] = [:]) throws -> RouteDrawing<String> {
    var line = try #require(try drawing(from: at(0)))
    let weighted = try airports().map {
        PickCandidate(id: $0.id, place: $0.place, weight: weights[$0.id] ?? 1)
    }
    _ = line.move(to: finger, among: weighted, camera: camera, viewport: viewport)
    return line
}

@Test(arguments: [
    (at(100, 20), "far"), (at(100, 30), "other"), (at(135), "far"), (at(137), nil), (at(10), "near"),
])
func theSnapIsTheNearestAirportWithin36Points(finger: ScreenPoint, snap: String?) throws {
    #expect(try moved(to: finger).snap == snap)
}

@Test func aWeightDoesNotMoveTheSnap() throws {
    #expect(try moved(to: at(100, 20), weights: ["other": 10]).snap == "far")
}

/// "near" is 10 points off, well within 36: it snaps only once the finger is nearer to it.
@Test(arguments: [at(0), at(4), at(-30)])
func theStartNeverSnapsAndNothingSnapsWhileTheFingerIsNearestToIt(finger: ScreenPoint) throws {
    #expect(try moved(to: finger).snap == nil)
}

@Test func liftingOnASnapGivesAPlanWithBothAirports() throws {
    #expect(try moved(to: at(100)).lift() == RouteDrawing.Plan(from: "start", to: "far"))
}

@Test(arguments: [at(0, 200), at(0)])
func liftingOffAnyAirportOrBackOnTheStartCancels(finger: ScreenPoint) throws {
    var line = try moved(to: at(100))
    _ = line.move(to: finger, among: try airports(), camera: camera, viewport: viewport)
    #expect(line.lift() == nil)
}

@Test func aSnapChangeIsReportedOnceNotOnceAMove() throws {
    var line = try #require(try drawing(from: at(0)))
    let among = try airports()
    var changes: [Bool] = []
    for finger in [at(50), at(90), at(100), at(105), at(100, 50), at(200), at(201)] {
        changes.append(line.move(to: finger, among: among, camera: camera, viewport: viewport))
        #expect(line.finger == finger)
    }
    #expect(changes == [false, true, false, false, true, true, false])
}

// MARK: - Drawing a line (S1.5d): lifting is the only commit

private func lineAirports() throws -> [PickCandidate<String>] {
    [try airport("start", -150), try airport("a", -50), try airport("b", 50), try airport("c", 150),
     try airport("d", 150, 70)]
}

@Test func aDragFromTheAirportGivesATwoStopLine() throws {
    let among = try lineAirports()
    var line = try #require(RouteDrawing(touch: at(-150), selected: "start", among: among, camera: camera,
                                         viewport: viewport))
    for finger in [at(-50), at(50), at(150)] {
        line = line.steer(to: finger, among: among, camera: camera, viewport: viewport)
    }
    #expect(line.lift()?.stops == ["start", "c"])
}

// MARK: - Editing a drawn line by its handles (S1.5d)

/// Takes a handle of `line`, moves the finger to each place in turn and gives the line to lift.
private func edited(_ line: [String], _ target: RouteDrawing<String>.Target, to fingers: [ScreenPoint],
                    maxStops: Int = 6) throws -> RouteDrawing<String> {
    let among = try lineAirports()
    var drawing = try #require(RouteDrawing(editing: line, target: target, touch: at(0, 300), maxStops: maxStops))
    for finger in fingers { drawing = drawing.steer(to: finger, among: among, camera: camera, viewport: viewport) }
    return drawing
}

@Test func theEndBarAddsAStopAfterTheTip() throws {
    let line = try edited(["start", "a"], .endBar, to: [at(50)])
    #expect(line.lift()?.stops == ["start", "a", "b"])
}

@Test(arguments: [
    (["start", "b"], 0, at(-50), ["start", "a", "b"]),
    (["start", "a", "c"], 1, at(50), ["start", "a", "b", "c"]),
])
func aLegDroppedOnACityPutsItBetweenTheLegsStops(line: [String], leg: Int, finger: ScreenPoint,
                                                 expected: [String]) throws {
    #expect(try edited(line, .leg(leg), to: [finger]).lift()?.stops == expected)
}

@Test func aLegDragAtMaxStopsChangesNothing() throws {
    let drawing = try edited(["start", "a", "b"], .leg(1), to: [at(150)], maxStops: 3)
    #expect(drawing.refused == "c")
    #expect(drawing.snap == nil)
    #expect(drawing.lift()?.stops == ["start", "a", "b"])
    #expect(drawing.changesLine == false)
}

@Test func aLegDragBelowMaxStopsRefusesNothing() throws {
    let drawing = try edited(["start", "a", "b"], .leg(1), to: [at(150)], maxStops: 4)
    #expect(drawing.refused == nil)
    #expect(drawing.lift()?.stops == ["start", "a", "c", "b"])
    #expect(drawing.changesLine)
}

@Test(arguments: [
    (["start", "a", "b"], 1, at(150), ["start", "c", "b"]),
    (["start", "a", "b", "c"], 2, at(150, 70), ["start", "a", "d", "c"]),
])
func aMiddleStopMovesToAnotherCity(line: [String], index: Int, finger: ScreenPoint, expected: [String]) throws {
    let drawing = try edited(line, .stop(index), to: [finger])
    #expect(drawing.lift()?.stops == expected)
    #expect(drawing.changesLine)
}

@Test(arguments: [
    (["start", "a", "b"], at(150, 70), ["start", "a", "d"]),
    (["start", "a", "b", "c"], at(150, 70), ["start", "a", "b", "d"]),
])
func movingTheTipOfALongLineChangesOnlyTheLastStop(line: [String], finger: ScreenPoint, expected: [String]) throws {
    #expect(try edited(line, .stop(line.count - 1), to: [finger]).lift()?.stops == expected)
}

/// The line is start, a, b, c at -150, -50, 50, 150. The dragged stop comes out when dropped on either neighbour.
@Test(arguments: [
    (3, at(50), ["start", "a", "b"]),
    (1, at(-150), ["start", "b", "c"]),
    (1, at(50), ["start", "b", "c"]),
    (2, at(-50), ["start", "a", "c"]),
    (2, at(150), ["start", "a", "c"]),
])
func aStopDroppedOnItsNeighbourIsRemoved(index: Int, finger: ScreenPoint, expected: [String]) throws {
    let drawing = try edited(["start", "a", "b", "c"], .stop(index), to: [finger])
    #expect(drawing.lift()?.stops == expected)
    #expect(drawing.changesLine)
}

@Test func theTipDroppedOnTheStartOfATwoStopLineCancels() throws {
    let drawing = try edited(["start", "a"], .stop(1), to: [at(-50), at(-150)])
    #expect(drawing.lift() == nil)
    #expect(drawing.changesLine == false)
}

/// No snap: the finger is over open sea, or came back to where the stop was.
@Test(arguments: [
    (RouteDrawing<String>.Target.stop(2), at(0, 300)),
    (RouteDrawing<String>.Target.endBar, at(0, 300)),
    (RouteDrawing<String>.Target.leg(0), at(0, 300)),
])
func liftingWithNoSnapSpringsTheLineBack(target: RouteDrawing<String>.Target, finger: ScreenPoint) throws {
    let drawing = try edited(["start", "a", "b"], target, to: [at(150), finger])
    #expect(drawing.snap == nil)
    #expect(drawing.lift()?.stops == ["start", "a", "b"])
    #expect(drawing.changesLine == false)
}

/// The line is start, a, b, c. A city already on it is no snap, except a neighbour of a moved stop.
@Test(arguments: [
    (RouteDrawing<String>.Target.endBar, at(-50), nil as String?),
    (RouteDrawing<String>.Target.endBar, at(-150), nil as String?),
    (RouteDrawing<String>.Target.leg(1), at(150), nil as String?),
    (RouteDrawing<String>.Target.leg(1), at(-150), nil as String?),
    (RouteDrawing<String>.Target.stop(2), at(150), "c"),
    (RouteDrawing<String>.Target.stop(2), at(-50), "a"),
    (RouteDrawing<String>.Target.stop(2), at(-150), nil as String?),
    (RouteDrawing<String>.Target.stop(3), at(-50), nil as String?),
    (RouteDrawing<String>.Target.stop(3), at(150), nil as String?),
])
func aCityOnTheLineIsNeverASnapExceptANeighbourOfAMovedStop(target: RouteDrawing<String>.Target,
                                                            finger: ScreenPoint, snap: String?) throws {
    let drawing = try edited(["start", "a", "b", "c"], target, to: [finger], maxStops: 8)
    #expect(drawing.snap == snap)
}

// A touch on the start with the card up draws a fresh leg, but one stray touch never wipes a line.

private func fresh(keeping old: [String], to fingers: [ScreenPoint]) throws -> RouteDrawing<String> {
    let among = try lineAirports()
    var drawing = try #require(RouteDrawing(touch: at(-150), selected: "start", among: among, camera: camera,
                                            viewport: viewport, keeping: old))
    for finger in fingers { drawing = drawing.steer(to: finger, among: among, camera: camera, viewport: viewport) }
    return drawing
}

@Test(arguments: [at(0, 300), at(-150)])
func aFreshDrawFromTheStartLiftedOnNothingKeepsTheOldLine(finger: ScreenPoint) throws {
    let drawing = try fresh(keeping: ["start", "a", "b", "c"], to: [at(150, 70), finger])
    #expect(drawing.lift()?.stops == ["start", "a", "b", "c"])
    #expect(drawing.changesLine == false)
}

@Test func aFreshDrawFromTheStartLiftedOnACityReplacesTheLine() throws {
    let drawing = try fresh(keeping: ["start", "a", "b", "c"], to: [at(150, 70)])
    #expect(drawing.lift()?.stops == ["start", "d"])
    #expect(drawing.changesLine)
}

@Test func aFreshDrawWithNoLineLiftedOnNothingCancels() throws {
    #expect(try fresh(keeping: [], to: [at(0, 300)]).lift() == nil)
}

/// The end bar follows the finger with the usual 36 pt snap and the 6 pt switch gain.
@Test(arguments: [(at(50 + 30), "b" as String?), (at(50 + 40), nil as String?)])
func theEndBarFollowsTheFingerWithTheUsualSnap(finger: ScreenPoint, snap: String?) throws {
    #expect(try edited(["start", "a"], .endBar, to: [finger]).snap == snap)
}

@Test func theEndBarKeepsTheSnapUntilAnotherIsClearlyCloser() throws {
    let among = [try airport("start", -150), try airport("a", -50), try airport("b", 50), try airport("e", 90)]
    var drawing = try #require(RouteDrawing(editing: ["start", "a"], target: .endBar, touch: at(0, 300)))
    // 70 is 20 from b and 20 from e: b is taken first, from 60, and held at 70.
    drawing = drawing.steer(to: at(60), among: among, camera: camera, viewport: viewport)
    #expect(drawing.snap == "b")
    drawing = drawing.steer(to: at(71), among: among, camera: camera, viewport: viewport)
    #expect(drawing.snap == "b")  // e is 19 away, b 21: not 6 pt closer
    drawing = drawing.steer(to: at(80), among: among, camera: camera, viewport: viewport)
    #expect(drawing.snap == "e")
}

// What the pen draws while a handle is held.

/// Open sea at the bottom: the finger holds no snap.
private let sea = at(0, 300)

@Test(arguments: [
    // The end bar: the line, then on to the finger.
    (["start", "a"], RouteDrawing<String>.Target.endBar, sea, ["start", "a"], 1 as Int?),
    // A leg bends through the finger, between its two stops.
    (["start", "a", "b"], RouteDrawing<String>.Target.leg(1), sea, ["start", "a", "b"], 1 as Int?),
    // A moved stop leaves its place to the finger, and the line goes on to the next stop.
    (["start", "a", "b", "c"], RouteDrawing<String>.Target.stop(2), sea, ["start", "a", "c"], 1 as Int?),
    // The tip: the line to the stop before it, then the finger.
    (["start", "a", "b"], RouteDrawing<String>.Target.stop(2), sea, ["start", "a"], 1 as Int?),
    // With a snap the pen goes through the snapped city and not the finger.
    (["start", "a"], RouteDrawing<String>.Target.endBar, at(50), ["start", "a", "b"], nil as Int?),
    (["start", "b"], RouteDrawing<String>.Target.leg(0), at(-50), ["start", "a", "b"], nil as Int?),
    (["start", "a", "b"], RouteDrawing<String>.Target.stop(1), at(150), ["start", "c", "b"], nil as Int?),
])
func theLegBendsThroughTheFingerWhileItHoldsNoSnap(line: [String], target: RouteDrawing<String>.Target,
                                                   finger: ScreenPoint, stops: [String], after: Int?) throws {
    let drawn = try edited(line, target, to: [finger]).drawn
    #expect(drawn.stops == stops)
    #expect(drawn.fingerAfter == after)
}

@Test func aFreshLegRunsFromTheStartToTheFingerWhateverLineWasKept() throws {
    #expect(try fresh(keeping: ["start", "a", "b"], to: [sea]).drawn == .init(stops: ["start"], fingerAfter: 0))
    #expect(try fresh(keeping: ["start", "a", "b"], to: [at(150)]).drawn == .init(stops: ["start", "c"], fingerAfter: nil, snapIndex: 1))
}

// The "also here" chips re-aim the end of the line, so only an edit of the end offers them.

private func alsoHere(_ line: [String], _ target: RouteDrawing<String>.Target, to finger: ScreenPoint) throws -> [String] {
    let among = [try airport("start", -150), try airport("a", -50), try airport("b", 50), try airport("e", 60)]
    var drawing = try #require(RouteDrawing(editing: line, target: target, touch: at(0, 300)))
    drawing = drawing.steer(to: finger, among: among, camera: camera, viewport: viewport)
    return drawing.alternatives(at: finger, among: among, camera: camera, viewport: viewport)
}

@Test func theEndBarOffersTheOtherCitiesNearTheFinger() throws {
    #expect(try alsoHere(["start", "a"], .endBar, to: at(52)) == ["e"])
}

/// Both b and e are free to snap, so an edit that offered chips would offer the one it did not take.
@Test(arguments: [
    (["start", "a"], RouteDrawing<String>.Target.leg(0)),
    (["start", "a", "x"], RouteDrawing<String>.Target.leg(1)),
    (["start", "a", "x"], RouteDrawing<String>.Target.stop(1)),
])
func aLegOrAMiddleStopEditOffersNoAlternatives(line: [String], target: RouteDrawing<String>.Target) throws {
    #expect(try alsoHere(line, target, to: at(54)) == [])
}

@Test func movingTheTipNeverOffersACityAlreadyOnTheLine() throws {
    #expect(try alsoHere(["start", "a", "b"], .stop(2), to: at(58)) == [])
}

// Where the snapped city stands in the drawn line, for the chip that names it.

@Test(arguments: [
    (["start", "a"], RouteDrawing<String>.Target.endBar, at(50), 2 as Int?),
    (["start", "b"], RouteDrawing<String>.Target.leg(0), at(-50), 1 as Int?),
    (["start", "a", "b"], RouteDrawing<String>.Target.stop(1), at(150), 1 as Int?),
    (["start", "a", "b"], RouteDrawing<String>.Target.stop(2), at(150), 2 as Int?),
    // Dropped on a neighbour, the stop comes out: the chip names the neighbour, where it is now.
    (["start", "a", "b", "c"], RouteDrawing<String>.Target.stop(2), at(-50), 1 as Int?),
    (["start", "a", "b", "c"], RouteDrawing<String>.Target.stop(2), at(150), 2 as Int?),
    (["start", "a", "b", "c"], RouteDrawing<String>.Target.stop(3), at(50), 2 as Int?),
    // No snap: nothing to name.
    (["start", "a"], RouteDrawing<String>.Target.endBar, sea, nil as Int?),
])
func theDrawnLineSaysWhereTheSnappedCityIs(line: [String], target: RouteDrawing<String>.Target,
                                           finger: ScreenPoint, index: Int?) throws {
    #expect(try edited(line, target, to: [finger]).drawn.snapIndex == index)
}

@Test func aFreshLegSnapsOnItsLastStop() throws {
    #expect(try fresh(keeping: [], to: [at(150)]).drawn.snapIndex == 1)
    #expect(try fresh(keeping: [], to: [sea]).drawn.snapIndex == nil)
}

// MARK: - The tip, taken as a handle (S1.5b's tip grab, on the handle path)

private typealias LinePlan = RouteDrawing<String>.Plan

@Test func liftingAGrabbedTipWithoutMovingGivesTheSamePlan() throws {
    #expect(try edited(["start", "a"], .stop(1), to: []).lift() == LinePlan(from: "start", to: "a"))
}

@Test func steeringAGrabbedTipOntoAnotherAirportReaims() throws {
    #expect(try edited(["start", "a"], .stop(1), to: [at(150)]).lift() == LinePlan(from: "start", to: "c"))
}

/// 8 pt from the start, as in S1.5b.
@Test func steeringAGrabbedTipBackToTheStartCancels() throws {
    #expect(try edited(["start", "a"], .stop(1), to: [at(-142)]).lift() == nil)
}

/// At 6 the line has room; at 4 it is full, and moving its tip is still no new stop, so nothing is refused.
@Test(arguments: [6, 4])
func movingTheTipOfAFullLineIsNotRefused(maxStops: Int) throws {
    let drawing = try edited(["start", "a", "b", "c"], .stop(3), to: [at(150, 70)], maxStops: maxStops)
    #expect(drawing.refused == nil)
    #expect(drawing.lift()?.stops == ["start", "a", "b", "d"])
}

/// The start, and a city that is not the tip's neighbour: the line springs back.
@Test(arguments: [at(-150), at(-50)])
func liftingATipOnACityOnTheLineThatIsNotItsNeighbourChangesNothing(finger: ScreenPoint) throws {
    let drawing = try edited(["start", "a", "b", "c"], .stop(3), to: [finger])
    #expect(drawing.lift()?.stops == ["start", "a", "b", "c"])
    #expect(drawing.changesLine == false)
}

/// A full line takes no new stop from the end bar either: the chip says so, and lifting changes nothing.
@Test func anEndBarEditAtMaxStopsChangesNothing() throws {
    let drawing = try edited(["start", "a", "b"], .endBar, to: [at(150)], maxStops: 3)
    #expect(drawing.refused == "c")
    #expect(drawing.lift()?.stops == ["start", "a", "b"])
    #expect(drawing.changesLine == false)
}

// MARK: - The light while dragging (S1.6d, Systems Detail 16.2 item 7)

@Test func whileDraggingAStopTheLightIsFromTheStopBefore() {
    let line = ["A", "B", "C", "D"]
    let pt = ScreenPoint(x: 0, y: 0)
    #expect(RouteDrawing(editing: line, target: .stop(2), touch: pt)?.lightStop == "B")
    #expect(RouteDrawing(editing: line, target: .stop(3), touch: pt)?.lightStop == "C")
    // A leg dragged onto a city: the stop at the leg's start.
    #expect(RouteDrawing(editing: line, target: .leg(1), touch: pt)?.lightStop == "B")
    // The end bar: the tip, the stop it continues from.
    #expect(RouteDrawing(editing: line, target: .endBar, touch: pt)?.lightStop == "D")
}
