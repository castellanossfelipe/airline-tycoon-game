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
