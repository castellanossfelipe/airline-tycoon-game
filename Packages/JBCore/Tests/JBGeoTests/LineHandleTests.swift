import Foundation
import JBGeo
import Testing

// Systems Detail 16.3 item 5: where the handles of a drawn line are, and which one a touch takes.

typealias Drawing = RouteDrawing<String>

private let screen = ScreenRect(x: 0, y: 0, width: 390, height: 844)
private let disc = ScreenDisc(centre: ScreenPoint(x: 195, y: 422), radius: 187)

private func point(_ x: Double, _ y: Double) -> ScreenPoint { ScreenPoint(x: x, y: y) }

private func endBar(tip: ScreenPoint, direction: ScreenPoint?, card: ScreenRect? = nil, stopCount: Int = 2,
                    maxStops: Int = 6) -> ScreenPoint? {
    Drawing.endBar(tip: tip, direction: direction, disc: disc, card: card, screen: screen,
                   stopCount: stopCount, maxStops: maxStops)
}

@Test func theEndBarSitsStraightOnWhenThereIsRoom() throws {
    let bar = try #require(endBar(tip: point(195, 422), direction: point(1, 0)))
    #expect(abs(bar.x - 239) < 1e-9 && abs(bar.y - 422) < 1e-9)
}

@Test(arguments: [(6, 6), (3, 3), (2, 2)])
func theEndBarIsNotOfferedAtMaxStops(stopCount: Int, maxStops: Int) {
    #expect(endBar(tip: point(195, 422), direction: point(1, 0), stopCount: stopCount, maxStops: maxStops) == nil)
}

@Test func theEndBarIsOfferedOneStopBelowMaxStops() {
    #expect(endBar(tip: point(195, 422), direction: point(1, 0), stopCount: 5, maxStops: 6) != nil)
}

/// A spot is free if it is on the globe, 44 pt in from the screen edge and not under the card. The stub
/// goes straight on along the tangent if its end is free; if not, it points from the tip toward the
/// screen middle (195, 422), pulled in 2 pt at a time to no less than 34 pt while it is not free.
@Test(arguments: [
    // Near the top of the globe, heading north: the straight end is off the globe; the middle is south.
    (point(195, 262), point(0, -1), nil as ScreenRect?, point(195, 306)),
    // A card over the straight end only.
    (point(250, 422), point(1, 0), ScreenRect(x: 280, y: 400, width: 60, height: 44), point(206, 422)),
    // 60 pt from the right edge: the straight end is within 44 pt of it.
    (point(330, 422), point(1, 0), nil as ScreenRect?, point(286, 422)),
    // As that, with a card over the full-length end toward the middle: pulled in, 2 pt at a time, to 40 pt.
    (point(330, 422), point(1, 0), ScreenRect(x: 270, y: 400, width: 19, height: 44), point(290, 422)),
])
func theEndBarPointsTowardTheScreenMiddleWhenStraightOnIsNotFree(
    tip: ScreenPoint, direction: ScreenPoint, card: ScreenRect?, expected: ScreenPoint) throws {
    let bar = try #require(endBar(tip: tip, direction: direction, card: card))
    #expect(abs(bar.x - expected.x) < 1e-9 && abs(bar.y - expected.y) < 1e-9)
}

@Test func theEndBarIsNilWhenTheWayToTheMiddleIsBlockedToo() {
    // A card over everything within 34 pt of the tip, and the straight end blocked.
    let card = ScreenRect(x: 150, y: 380, width: 170, height: 90)
    #expect(endBar(tip: point(250, 422), direction: point(1, 0), card: card) == nil)
}

@Test func theEndBarIsNilForATipAtTheMiddleWhoseStraightEndIsBlocked() {
    let card = ScreenRect(x: 220, y: 400, width: 60, height: 44)
    #expect(endBar(tip: point(195, 422), direction: point(1, 0), card: card) == nil)
}

@Test func theEndBarPointsTowardTheMiddleWhenNoTangentIsKnown() throws {
    let bar = try #require(endBar(tip: point(250, 422), direction: nil))
    #expect(abs(bar.x - 206) < 1e-9 && abs(bar.y - 422) < 1e-9)
}

@Test func theEndBarIsNilWhenNoSpotIsFree() {
    // A card over the whole screen.
    #expect(endBar(tip: point(195, 422), direction: point(1, 0), card: screen) == nil)
}

private let flatViewport = GlobeViewport(width: 390, height: 844, globeRadius: 187)
private let flatCamera = GlobeCamera(centre: LatLon(latDeg: 0, lonDeg: 0))

/// Along 50°N from 60°W to 60°E the arc bulges north, so at the tip it is already heading south on
/// screen, while the chord from the previous stop is level.
@Test func theEndBarDirectionIsTheArcsTangentAtTheTipNotTheChord() throws {
    let from = LatLon(latDeg: 50, lonDeg: -60)
    let to = LatLon(latDeg: 50, lonDeg: 60)
    let a = try #require(flatCamera.screenPoint(of: from, in: flatViewport))
    let b = try #require(flatCamera.screenPoint(of: to, in: flatViewport))
    #expect(abs(a.y - b.y) < 1e-6)  // the chord is level
    let direction = try #require(Drawing.tipDirection(from: from, to: to, camera: flatCamera, viewport: flatViewport))
    #expect(abs(hypot(direction.x, direction.y) - 1) < 1e-9)
    #expect(direction.x > 0 && direction.y > 0.3)
}

@Test func noEndBarDirectionWhenAnEndIsOnTheFarSide() {
    let direction = Drawing.tipDirection(from: LatLon(latDeg: 0, lonDeg: 0), to: LatLon(latDeg: 0, lonDeg: 150),
                                         camera: flatCamera, viewport: flatViewport)
    #expect(direction == nil)
}

// MARK: - Which handle a touch takes

private let lineStops: [ScreenPoint?] = [point(50, 300), point(250, 300), point(250, 500)]
private let lineEndBar: ScreenPoint? = point(250, 544)

/// A stop wins over the end bar even where the bar is nearer; within a kind the nearest wins.
@Test(arguments: [
    (lineStops, point(250, 527), Drawing.Target.stop(2)),
    (lineStops, point(240, 300), Drawing.Target.stop(1)),
    (lineStops, point(250, 555), Drawing.Target.endBar),
    ([point(50, 300), point(250, 300), point(270, 300)] as [ScreenPoint?], point(262, 300), Drawing.Target.stop(2)),
    ([point(50, 300), point(250, 300), point(270, 300)] as [ScreenPoint?], point(256, 300), Drawing.Target.stop(1)),
])
func targetsPickStopThenEndBarThenLegNearestFirst(stops: [ScreenPoint?], touch: ScreenPoint, expected: Drawing.Target) {
    #expect(Drawing.target(at: touch, stops: stops, endBar: lineEndBar, legs: []) == expected)
}

private let lineLegs: [[ScreenPoint?]] = [[point(50, 300), point(250, 300)], [point(250, 300), point(250, 500)]]

/// A leg is taken within 22 pt of the line, and only 44 pt or more from both its stops.
@Test(arguments: [
    (point(150, 310), Drawing.Target.leg(0)),
    (point(150, 318), Drawing.Target.leg(0)),
    (point(150, 325), nil),
    (point(96, 300), Drawing.Target.leg(0)),
    (point(90, 300), nil),
    (point(206, 300), Drawing.Target.leg(0)),
    (point(210, 300), nil),
    (point(240, 400), Drawing.Target.leg(1)),
])
func aLegIsGrabbedOnlyAwayFromItsStops(touch: ScreenPoint, expected: Drawing.Target?) {
    #expect(Drawing.target(at: touch, stops: lineStops, endBar: lineEndBar, legs: lineLegs) == expected)
}

/// Where two legs cross, the nearer one wins.
@Test func theNearestLegWinsWhereTwoLegsCross() {
    let stops: [ScreenPoint?] = [point(0, 300), point(300, 300), point(150, 0), point(150, 600)]
    let legs: [[ScreenPoint?]] = [[point(0, 300), point(300, 300)], [point(300, 300), point(150, 0)],
                                  [point(150, 0), point(150, 600)]]
    #expect(Drawing.target(at: point(152, 306), stops: stops, endBar: nil, legs: legs) == .leg(2))
    #expect(Drawing.target(at: point(158, 301), stops: stops, endBar: nil, legs: legs) == .leg(0))
}

/// The start is not a handle, and open ground is the globe's.
@Test(arguments: [point(50, 300), point(52, 304), point(150, 400), point(400, 700)])
func aTouchOnNoTargetTurnsTheGlobe(touch: ScreenPoint) {
    #expect(Drawing.target(at: touch, stops: lineStops, endBar: lineEndBar, legs: lineLegs) == nil)
}

@Test func aFarSideStopOrLegPartIsNeverATarget() {
    let stops: [ScreenPoint?] = [point(50, 300), nil, point(250, 500)]
    let legs: [[ScreenPoint?]] = [[point(50, 300), nil], [nil, point(250, 500)]]
    #expect(Drawing.target(at: point(250, 505), stops: stops, endBar: nil, legs: legs) == .stop(2))
    #expect(Drawing.target(at: point(150, 400), stops: stops, endBar: nil, legs: legs) == nil)
}

@Test func aLegIsSampledInAFixedNumberOfStretchesAndKeepsItsEnds() throws {
    let from = LatLon(latDeg: 50, lonDeg: -60)
    let to = LatLon(latDeg: 50, lonDeg: 60)
    let line = Drawing.legLine(from: from, to: to, camera: flatCamera, viewport: flatViewport)
    #expect(line.count == Drawing.legSamples + 1)
    #expect(line.first == flatCamera.screenPoint(of: from, in: flatViewport))
    #expect(line.last == flatCamera.screenPoint(of: to, in: flatViewport))
    let short = Drawing.legLine(from: from, to: LatLon(latDeg: 50, lonDeg: -50), camera: flatCamera, viewport: flatViewport)
    #expect(short.count == Drawing.legSamples + 1)
}

@Test func partsOfALegOnTheFarSideAreNil() {
    let line = Drawing.legLine(from: LatLon(latDeg: 0, lonDeg: 0), to: LatLon(latDeg: 0, lonDeg: 150),
                               camera: flatCamera, viewport: flatViewport)
    #expect(line.count == Drawing.legSamples + 1)
    #expect(line.first.flatMap { $0 } != nil && line.last.flatMap { $0 } == nil)
    #expect(line.contains { $0 == nil })
}

// MARK: - The handles of a line on the screen

private let handlePlaces = [LatLon(latDeg: 0, lonDeg: -20), LatLon(latDeg: 0, lonDeg: 0)]

private func handles(card: ScreenRect? = nil, maxStops: Int = 6) -> Drawing.Handles {
    Drawing.handles(of: handlePlaces, camera: flatCamera, viewport: flatViewport, card: card, maxStops: maxStops)
}

@Test func theHandlesOfALineAreItsStopsLegsAndEndBarOnTheScreen() throws {
    let h = handles()
    #expect(h.stops == handlePlaces.map { flatCamera.screenPoint(of: $0, in: flatViewport) })
    #expect(h.legs.map(\.count) == [Drawing.legSamples + 1])
    let tip = try #require(h.stops.last.flatMap { $0 })
    let bar = try #require(h.endBar)
    #expect(abs(bar.x - (tip.x + 44)) < 1e-6 && abs(bar.y - tip.y) < 1e-6)
    #expect(h.endBarDirection == ScreenPoint(x: 1, y: 0))
    #expect(h.target(at: tip) == .stop(1))
    #expect(h.target(at: bar) == .endBar)
    #expect(h.target(at: try #require(h.stops.first.flatMap { $0 })) == nil)
}

@Test func theHandlesHaveNoEndBarAtMaxStopsOrWhenNoSpotIsFree() {
    #expect(handles(maxStops: 2).endBar == nil)
    #expect(handles(card: ScreenRect(x: 0, y: 0, width: 390, height: 844)).endBar == nil)
}

/// A tip east of the middle, so that "toward the middle" is west.
private let eastPlaces = [LatLon(latDeg: 0, lonDeg: 10), LatLon(latDeg: 0, lonDeg: 30)]

@Test func theEndBarAvoidsTheCardRectAndThenPointsTowardTheMiddle() throws {
    let tip = try #require(flatCamera.screenPoint(of: eastPlaces[1], in: flatViewport))
    let card = ScreenRect(x: tip.x + 20, y: tip.y - 10, width: 100, height: 20)
    let h = Drawing.handles(of: eastPlaces, camera: flatCamera, viewport: flatViewport, card: card, maxStops: 6)
    let bar = try #require(h.endBar)
    #expect(!card.contains(bar))
    #expect(abs(bar.x - (tip.x - 44)) < 1e-6 && abs(bar.y - tip.y) < 1e-6)
    // The stub's direction is the one it was drawn in.
    #expect(h.endBarDirection == ScreenPoint(x: -1, y: 0))
}

@Test func theEndBarFallsBackToTheMiddleWhenTheLegsOtherEndIsOnTheFarSide() throws {
    // The previous stop is hidden, so there is no tangent; the tip is on the near side, east of the middle.
    let places = [LatLon(latDeg: 0, lonDeg: 175), LatLon(latDeg: 0, lonDeg: 30)]
    let h = Drawing.handles(of: places, camera: flatCamera, viewport: flatViewport, card: nil, maxStops: 6)
    let tip = try #require(h.stops.last.flatMap { $0 })
    let bar = try #require(h.endBar)
    #expect(abs(bar.x - (tip.x - 44)) < 1e-6 && abs(bar.y - tip.y) < 1e-6)
}

/// A long leg bulges away from its chord; it is taken along the curve, so a fixed, fine sampling matters.
@Test func aLongLegIsGrabbedAlongItsCurveNotItsChord() throws {
    let from = LatLon(latDeg: 50, lonDeg: -60)
    let to = LatLon(latDeg: 50, lonDeg: 60)
    let places = [from, to]
    let h = Drawing.handles(of: places, camera: flatCamera, viewport: flatViewport, card: nil, maxStops: 6)
    for fraction in [0.35, 0.5, 0.65] {
        let onArc = try #require(flatCamera.screenPoint(of: GreatCircle.place(from: from, to: to, fraction: fraction),
                                                        in: flatViewport))
        #expect(h.target(at: onArc) == .leg(0), "at \(fraction)")
    }
}

/// The sampled line stays within 3 pt of the arc it stands for, so a touch on the drawn line is a touch on it.
@Test func aSampledLegStaysWithinThreePointsOfItsArc() throws {
    let from = LatLon(latDeg: 50, lonDeg: -60)
    let to = LatLon(latDeg: 50, lonDeg: 60)
    let line = Drawing.legLine(from: from, to: to, camera: flatCamera, viewport: flatViewport).compactMap { $0 }
    func gap(_ p: ScreenPoint) -> Double {
        zip(line, line.dropFirst()).map { a, b -> Double in
            let dx = b.x - a.x, dy = b.y - a.y
            let squared = dx * dx + dy * dy
            let t = squared == 0 ? 0 : max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / squared))
            return hypot(a.x + t * dx - p.x, a.y + t * dy - p.y)
        }.min() ?? .infinity
    }
    for step in 1..<100 {
        let place = GreatCircle.place(from: from, to: to, fraction: Double(step) / 100)
        let point = try #require(flatCamera.screenPoint(of: place, in: flatViewport))
        #expect(gap(point) < 3, "at \(step)%")
    }
}

/// A stop is taken within 30 pt of it, and not beyond (the tip, 100 pt from the start, as in S1.5b).
@Test(arguments: [
    (point(295, 442), Drawing.Target.stop(1)),
    (point(325, 422), Drawing.Target.stop(1)),
    (point(326, 422), nil),
    (point(295, 453), nil),
])
func aStopIsGrabbedOnlyWithin30Points(touch: ScreenPoint, expected: Drawing.Target?) {
    let stops: [ScreenPoint?] = [point(195, 422), point(295, 422)]
    #expect(Drawing.target(at: touch, stops: stops, endBar: nil, legs: []) == expected)
}

/// The start is never a stop target, however near the touch is: a touch on it draws a new leg.
@Test(arguments: [point(195, 422), point(205, 422), point(195, 442)])
func theStartIsNeverAStopTarget(touch: ScreenPoint) {
    let stops: [ScreenPoint?] = [point(195, 422), point(295, 422)]
    #expect(Drawing.target(at: touch, stops: stops, endBar: nil, legs: []) != .stop(0))
    #expect(Drawing.target(at: touch, stops: stops, endBar: nil, legs: []) == nil)
}
