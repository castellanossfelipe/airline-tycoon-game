import Foundation
import JBGeo
import Testing

// A ring drawn on the ground that is a given size on screen.

private let viewport = GlobeViewport(width: 390, height: 844, globeRadius: 187)

private func radiusKm(_ screenPt: Double, zoom: Double) -> Double {
    RangeRing.radiusKm(screenPt: screenPt, zoom: zoom, viewport: viewport)
}

@Test func radiusKmIsThirtyPointsAtZoomOne() {
    #expect(abs(radiusKm(30, zoom: 1) - 30.0 / 187 * Earth.radiusKm) < 1e-9)
}

@Test func radiusKmHalvesWhenZoomDoubles() {
    #expect(abs(radiusKm(30, zoom: 2) - radiusKm(30, zoom: 1) / 2) < 1e-9)
}

@Test(arguments: [1.0, 2.5, 10])
func aRingOfThatRadiusIsThirtyPointsAcrossAtTheCentre(zoom: Double) throws {
    let camera = GlobeCamera(centre: LatLon(latDeg: 40.78, lonDeg: -73.87), zoom: zoom)
    let middle = try #require(camera.screenPoint(of: camera.centre, in: viewport))
    let ring = RangeRing.points(around: camera.centre, radiusKm: radiusKm(30, zoom: zoom))
    try #require(ring.count > 100)
    for point in ring {
        let drawn = try #require(camera.screenPoint(of: LatLon(point), in: viewport))
        #expect(abs(hypot(drawn.x - middle.x, drawn.y - middle.y) - 30) < 0.5)
    }
}
