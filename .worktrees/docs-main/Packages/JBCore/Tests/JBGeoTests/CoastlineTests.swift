import Foundation
import JBGeo
import Testing

/// An iPhone 13: the globe's radius at zoom 1 is half the width, less 8 pt.
private let phone = GlobeViewport(width: 390, height: 844, globeRadius: 187)

private func chunk(_ places: [(lat: Double, lon: Double)], appearing: Double = 1) -> CoastlineChunk {
    CoastlineChunk(places.map { CoastlinePoint(LatLon(latDeg: $0.lat, lonDeg: $0.lon), appearZoom: appearing) })
}

private func visible(_ chunks: [CoastlineChunk], lat: Double, lon: Double, zoom: Double = 1) -> [CoastlineLine] {
    Coastline(fadeFactor: 1.2, chunks: chunks)
        .visibleLines(camera: GlobeCamera(centre: LatLon(latDeg: lat, lonDeg: lon), zoom: zoom), viewport: phone)
}

private func lines(_ chunks: [CoastlineChunk], lat: Double, lon: Double, zoom: Double = 1) -> [[Vector3]] {
    visible(chunks, lat: lat, lon: lon, zoom: zoom).map(\.points)
}

// What a zoom draws.

/// An island that appears at zoom 2, its coast filling in after.
private let island = [(0.0, 2.0), (1.0, 5.0), (2.0, 3.0), (3.0, 6.0), (4.0, 2.0)].map {
    CoastlinePoint(LatLon(latDeg: 0, lonDeg: $0.0), appearZoom: $0.1)
}

private func places(_ longitudes: [Double]) -> [Vector3] {
    longitudes.map { LatLon(latDeg: 0, lonDeg: $0).unitVector }
}

@Test(arguments: [(2, [0, 4]), (2.9, [0, 4]), (3, [0, 2, 4]), (5, [0, 1, 2, 4]), (6, [0, 1, 2, 3, 4]),
                  (10, [0, 1, 2, 3, 4])] as [(Double, [Double])])
func aZoomDrawsThePointsThatHaveAppeared(zoom: Double, longitudes: [Double]) {
    #expect(CoastlineChunk(island).points(atZoom: zoom) == places(longitudes))
}

@Test func pointsOnlyAppearAsZoomGrows() {
    let built = CoastlineChunk(island)
    var before: [Vector3] = []
    for zoom in stride(from: 1.0, through: 10, by: 0.1) {
        let now = built.points(atZoom: zoom)
        #expect(before.allSatisfy(now.contains), "zoom \(zoom)")
        before = now
    }
    #expect(before.count == island.count)
}

@Test(arguments: [(1, false), (2.49, false), (2.51, true), (3, true), (10, true)] as [(Double, Bool)])
func islandAppearsOnlyWhenBigEnough(zoom: Double, drawn: Bool) {
    // The build gives each island its zoom by size; here it is 3.
    let island = chunk([(0, 0), (0, 1)], appearing: 3)
    #expect(lines([island], lat: 0, lon: 0, zoom: zoom).isEmpty == !drawn)
}

@Test func islandFadeRampsWithZoom() {
    let island = chunk([(0, 0), (0, 1)], appearing: 3)
    func opacity(_ zoom: Double) -> Double { island.opacity(atZoom: zoom, fadeFactor: 1.2) }

    #expect(opacity(2.5) == 0)
    // Halfway through the fade, in ratios of zoom.
    #expect(abs(opacity(3 / 1.2.squareRoot()) - 0.5) < 1e-9)
    #expect(opacity(2.99) < 1)
    #expect(opacity(3) == 1)
    #expect(opacity(10) == 1)
    let ramp = stride(from: 2.5, through: 3, by: 0.05).map(opacity)
    #expect(ramp == ramp.sorted())
    #expect(visible([island], lat: 0, lon: 0, zoom: 2.8).map(\.opacity) == [opacity(2.8)])
}

@Test func aFadingIslandIsDrawnWithThePointsItWillAppearWith() {
    #expect(lines([CoastlineChunk(island)], lat: 0, lon: 0, zoom: 1.8) == [places([0, 4])])
}

@Test func chunkWithNothingToDrawIsSkipped() {
    let late = chunk([(0, 0), (0, 1)], appearing: 6)
    let always = chunk([(1, 0), (1, 1)])
    #expect(late.appearZoom == 6)
    #expect(lines([late, always], lat: 0, lon: 0, zoom: 1) == [always.points(atZoom: 1)])
    #expect(lines([late, always], lat: 0, lon: 0, zoom: 4.9) == [always.points(atZoom: 4.9)])
    #expect(lines([late, always], lat: 0, lon: 0, zoom: 6).count == 2)
}

@Test func theFileGivesEachPointItsZoomAsAStep() throws {
    let json = """
    {"detail": {"fullZoom": 6, "zoomSteps": 19, "fadeFactor": 1.2},
     "lines": [[[0, 0, 19], [1, 0, 0], [2, 0, 19]]]}
    """
    let coastline = try JSONDecoder().decode(CoastlineFile.self, from: Data(json.utf8)).coastline
    let chunk = try #require(coastline.chunks.first)
    #expect(coastline.fadeFactor == 1.2)
    #expect(chunk.appearZoom == 1)
    #expect(chunk.points(atZoom: 5.99) == places([0, 2]))
    #expect(chunk.points(atZoom: 6) == places([0, 1, 2]))
}

// Bounding circles.

private func expectCircleHolds(_ places: [(lat: Double, lon: Double)], within limitDeg: Double,
                               sourceLocation: SourceLocation = #_sourceLocation) {
    let built = chunk(places)
    #expect(built.points(atZoom: 1).count == places.count, sourceLocation: sourceLocation)
    for point in built.points(atZoom: 1) {
        #expect(angle(built.middle, point) <= built.radius + 1e-12, sourceLocation: sourceLocation)
    }
    #expect(built.radius <= limitDeg * .pi / 180, sourceLocation: sourceLocation)
}

@Test func boundingCircleHoldsEveryPointOfTheChunk() {
    expectCircleHolds([(10, 10), (14, 11), (11, 19), (9, 13), (12, 15)], within: 10)
}

@Test func boundingCircleWorksAcrossTheAntimeridianAndPoles() {
    expectCircleHolds([(-17, 179), (-16, -179.5), (-18, 179.8)], within: 2)
    expectCircleHolds([(88, 0), (89, 90), (88, 180), (89, -90)], within: 3)
    expectCircleHolds([(-88, 10), (-89, 190 - 360), (-88.5, 100)], within: 3)
}

// Culling.

@Test func farSideChunkIsCulled() {
    let far = chunk([(0, 175), (1, 178)])
    #expect(lines([far], lat: 0, lon: 0).isEmpty)
    #expect(lines([far], lat: 0, lon: 180).count == 1)
}

@Test func offScreenChunkIsCulledWhenZoomedIn() {
    // At zoom 6 the screen reaches about 10 degrees to each side and 22 up and down.
    let aside = chunk([(0, 30), (1, 31)])
    #expect(lines([aside], lat: 0, lon: 0, zoom: 1).count == 1)
    #expect(lines([aside], lat: 0, lon: 0, zoom: 6).isEmpty)
}

@Test(arguments: [
    // Over the limb at zoom 1: one end near side, one far; the middle of the second is behind.
    ([(0, 80), (0, 100)], 1),
    ([(0, 85), (0, 105)], 1),
    // Over the side of the screen at zoom 6, with its middle off the screen.
    ([(0, 9), (0, 25)], 6),
    // Over the top of the screen at zoom 6.
    ([(20, 0), (40, 0)], 6),
] as [([(Double, Double)], Double)])
func chunkStraddlingTheLimbOrScreenEdgeIsKept(places: [(Double, Double)], zoom: Double) {
    let across = chunk(places.map { (lat: $0.0, lon: $0.1) })
    #expect(lines([across], lat: 0, lon: 0, zoom: zoom).count == 1)
}

@Test func cullingNeverDropsAVisiblePiece() {
    // Short and long pieces of coast all over the globe.
    var chunks: [CoastlineChunk] = []
    for lat in stride(from: -85.0, through: 80, by: 15) {
        for lon in stride(from: -180.0, to: 180, by: 24) {
            let size = (lat + lon).truncatingRemainder(dividingBy: 7).magnitude + 0.5
            chunks.append(chunk([(lat, lon), (lat + size, lon + size), (lat, lon + 2 * size)]))
        }
    }
    var shown = 0
    var culled = 0
    for zoom in [1.0, 2.99, 6, 10] {
        for lat in stride(from: -90.0, through: 90, by: 30) {
            for lon in stride(from: -180.0, to: 180, by: 40) {
                let camera = GlobeCamera(centre: LatLon(latDeg: lat, lonDeg: lon), zoom: zoom)
                let drawn = lines(chunks, lat: lat, lon: lon, zoom: zoom)
                culled += chunks.count - drawn.count
                for piece in chunks where onScreen(piece, camera) {
                    shown += 1
                    #expect(drawn.contains(piece.points(atZoom: zoom)), "centre \(lat) \(lon) zoom \(zoom)")
                }
            }
        }
    }
    #expect(shown > 100)
    #expect(culled > 1_000)
}

/// Whether any place along the chunk's segments shows on the phone.
private func onScreen(_ chunk: CoastlineChunk, _ camera: GlobeCamera) -> Bool {
    let points = chunk.points(atZoom: 10)
    return zip(points, points.dropFirst()).contains { a, b in
        (0...20).contains { step in
            let t = Double(step) / 20
            let place = LatLon(Vector3(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t,
                                       z: a.z + (b.z - a.z) * t))
            guard let point = camera.screenPoint(of: place, in: phone) else { return false }
            return (0...phone.width).contains(point.x) && (0...phone.height).contains(point.y)
        }
    }
}

// The projection with its axes worked out once.

@Test func precomputedProjectionMatchesTheExistingOne() {
    var points: [Vector3] = []
    for lat in stride(from: -90.0, through: 90, by: 22.5) {
        for lon in stride(from: -180.0, through: 180, by: 45) {
            points.append(LatLon(latDeg: lat, lonDeg: lon).unitVector)
        }
    }
    for lat in stride(from: -90.0, through: 90, by: 30) {
        for lon in stride(from: -180.0, through: 150, by: 30) {
            let projection = OrthographicProjection(centre: LatLon(latDeg: lat, lonDeg: lon))
            let axes = projection.axes
            for point in points {
                #expect(axes.project(point) == projection.project(point))
            }
        }
    }
}

// The same rule as the build's, on the real coast.

private struct Fixture: Decodable {
    struct View: Decodable {
        var lat, lon, zoom: Double
        var chunks, points, fading: Int
    }

    var width, height, globeRadius: Double
    var views: [View]
}

@Test func cullingMatchesThePythonRuleOnTheRealCoast() throws {
    let package = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBGeoTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
    let fixture = try JSONDecoder().decode(Fixture.self, from: Data(contentsOf:
        package.appendingPathComponent("Tests/Fixtures/coastline_views.json")))
    let file = try JSONDecoder().decode(CoastlineFile.self, from: Data(contentsOf:
        package.deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("App/Resources/World/coastlines.json")))
    let coastline = file.coastline
    let viewport = GlobeViewport(width: fixture.width, height: fixture.height, globeRadius: fixture.globeRadius)

    #expect(fixture.views.count >= 12)
    for view in fixture.views {
        let camera = GlobeCamera(centre: LatLon(latDeg: view.lat, lonDeg: view.lon), zoom: view.zoom)
        let drawn = coastline.visibleLines(camera: camera, viewport: viewport)
        let name: Comment = "centre \(view.lat) \(view.lon) zoom \(view.zoom)"
        #expect(drawn.count == view.chunks, name)
        #expect(drawn.reduce(0) { $0 + $1.points.count } == view.points, name)
        #expect(drawn.filter { $0.opacity < 1 }.reduce(0) { $0 + $1.points.count } == view.fading, name)
    }
}

/// A circle 28° wide has an arc about 0.5% longer than the straight line across it. On the real
/// coast the chunks are too small for that to change a count, so this one is made big.
@Test func cullingUsesStraightLineRadiusNotArcLength() {
    let radius = 28.0 * .pi / 180
    let straight = 2 * sin(radius / 2)
    let zoom = 6.0
    // Half the screen's width, in globe radii: a middle this far out and no more is on screen.
    let edge = phone.width / 2 / (phone.globeRadius * zoom)

    /// A chunk about a place on the equator whose projected middle is `beyond` past the screen's side.
    func wide(beyond: Double) -> CoastlineChunk {
        let lon = asin(edge + beyond) * 180 / .pi
        return chunk([(28, lon), (0, lon + 28), (-28, lon), (0, lon - 28)])
    }

    let between = wide(beyond: (straight + radius) / 2)
    #expect(abs(between.radius - radius) < 1e-9)
    #expect(lines([between], lat: 0, lon: 0, zoom: zoom).isEmpty)
    // Just within the straight-line radius it is kept.
    #expect(lines([wide(beyond: straight - 0.0005)], lat: 0, lon: 0, zoom: zoom).count == 1)
}
