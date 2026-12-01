import Foundation
import JBGeo
import Testing

// Systems Detail 16.3 item 5: where the handles of a drawn line are, and which one a touch takes.

private typealias Drawing = RouteDrawing<String>

private let screen = ScreenRect(x: 0, y: 0, width: 390, height: 844)
private let disc = ScreenDisc(centre: ScreenPoint(x: 195, y: 422), radius: 187)

private func point(_ x: Double, _ y: Double) -> ScreenPoint { ScreenPoint(x: x, y: y) }

private func endBar(tip: ScreenPoint, direction: ScreenPoint, card: ScreenRect? = nil, stopCount: Int = 2,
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

private let diag = 44 * 0.5.squareRoot()

/// A spot is free if it is on the globe, 44 pt in from the screen edge and not under the card. From the
/// straight spot the bar turns 45° at a time, alternating clockwise (on screen) and anticlockwise:
/// 0, +45, -45, +90, -90, +135, -135, 180.
@Test(arguments: [
    // Near the top of the globe, heading north: straight, and both 45° spots, are off the globe; east is on it.
    (point(195, 262), point(0, -1), nil as ScreenRect?, point(239, 262)),
    // A card over the straight spot only: the clockwise 45° spot is free.
    (point(195, 422), point(1, 0), ScreenRect(x: 220, y: 400, width: 60, height: 44), point(195 + diag, 422 + diag)),
    // The card covers that one too: the anticlockwise 45° spot is next.
    (point(195, 422), point(1, 0), ScreenRect(x: 220, y: 400, width: 60, height: 80), point(195 + diag, 422 - diag)),
    // 60 pt from the right edge: the straight spot and both 45° spots are within 44 pt of it; south is not.
    (point(330, 422), point(1, 0), nil as ScreenRect?, point(330, 466)),
])
func theEndBarTurnsToTheFirstFreeSpotOffTheGlobeUnderTheCardOrAtTheEdge(
    tip: ScreenPoint, direction: ScreenPoint, card: ScreenRect?, expected: ScreenPoint) throws {
    let bar = try #require(endBar(tip: tip, direction: direction, card: card))
    #expect(abs(bar.x - expected.x) < 1e-9 && abs(bar.y - expected.y) < 1e-9)
}

@Test func theEndBarIsNilWhenNoSpotIsFree() {
    // A card over the whole screen.
    #expect(endBar(tip: point(195, 422), direction: point(1, 0), card: screen) == nil)
}
