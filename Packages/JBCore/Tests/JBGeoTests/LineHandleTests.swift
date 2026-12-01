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
