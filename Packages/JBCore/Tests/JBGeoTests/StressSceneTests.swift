import Foundation
import Testing
import JBGeo

/// An iPhone 13 in portrait.
private let viewport = GlobeViewport(width: 390, height: 844, globeRadius: 187)

/// The five views of gate G0.
private let views: [GlobeCamera] = [
    GlobeCamera(centre: LatLon(latDeg: 40, lonDeg: -40), zoom: 1),
    GlobeCamera(centre: LatLon(latDeg: 40.71, lonDeg: -74.01), zoom: 4),
    GlobeCamera(centre: LatLon(latDeg: 40.71, lonDeg: -74.01), zoom: 10),
    GlobeCamera(centre: LatLon(latDeg: 65, lonDeg: 10), zoom: 5.1),
    GlobeCamera(centre: LatLon(latDeg: 60, lonDeg: 10), zoom: 6),
]

struct StressSceneTests {
    @Test func stressSceneHasTwentyArcs() {
        #expect(StressScene.arcs.count == 20)
    }

    @Test func aStressArcCrossesTheAntimeridian() {
        #expect(StressScene.arcs.contains { arc in
            let longitudes = GreatCircle.arc(from: arc.from, to: arc.to).map { LatLon($0).lonDeg }
            // A jump of more than half way round between neighbours is the line at 180°.
            return zip(longitudes, longitudes.dropFirst()).contains { abs($0 - $1) > 180 }
        })
    }

    @Test func aStressArcRunsNearAPole() {
        #expect(StressScene.arcs.contains { arc in
            GreatCircle.arc(from: arc.from, to: arc.to).contains { abs(LatLon($0).latDeg) > 75 }
        })
    }

    @Test func aStressArcIsOverTenThousandKilometres() {
        #expect(StressScene.arcs.contains { arc in
            angle(arc.from.unitVector, arc.to.unitVector) * Earth.radiusKm > 10_000
        })
    }

    @Test func zoomOneNeverShowsFewerThanFortyLabelsOverAFullTurn() {
        let start = views[0]
        let places = StressScene.sceneLabelPlaces(for: start, in: viewport)
        var camera = start
        // Every tenth of a degree.
        let lowest = (0..<3_600).map { step in
            camera.centre.lonDeg = remainder(start.centre.lonDeg + Double(step) / 10, 360)
            return places.filter { camera.screenPoint(of: $0, in: viewport) != nil }.count
        }.min() ?? 0
        #expect(lowest >= 40)
    }

    @Test(arguments: views)
    func onlyZoomOneHasLabelsOnTheFarSide(camera: GlobeCamera) {
        let places = StressScene.sceneLabelPlaces(for: camera, in: viewport)
        let projection = OrthographicProjection(centre: camera.centre)
        let hidden = places.filter { projection.project($0).depth < 0 }.count
        #expect(places.count == (camera.zoom == 1 ? 80 : 40))
        #expect(camera.zoom == 1 ? hidden > 0 : hidden == 0)
    }

    @Test(arguments: views)
    func everyStressLabelStartsOnScreen(camera: GlobeCamera) {
        let places = StressScene.labelPlaces(for: camera, in: viewport)
        #expect(places.count == 40)
        for place in places {
            guard let point = camera.screenPoint(of: place, in: viewport) else {
                Issue.record("\(place) is not seen")
                continue
            }
            #expect(point.x >= 0 && point.x <= viewport.width)
            #expect(point.y >= 0 && point.y <= viewport.height)
        }
    }

    @Test(arguments: views)
    func everyStressLabelStartsOnTheNearSide(camera: GlobeCamera) {
        let places = StressScene.labelPlaces(for: camera, in: viewport)
        #expect(places.count == 40)
        let projection = OrthographicProjection(centre: camera.centre)
        #expect(places.allSatisfy { projection.project($0).depth > 0 })
    }

    @Test(arguments: views)
    func stressLabelsDoNotShareAPlace(camera: GlobeCamera) {
        let points = StressScene.labelPlaces(for: camera, in: viewport)
            .compactMap { camera.screenPoint(of: $0, in: viewport) }
        #expect(points.count == 40)
        for (index, a) in points.enumerated() {
            for b in points.dropFirst(index + 1) {
                #expect(abs(a.x - b.x) > 5 || abs(a.y - b.y) > 5)
            }
        }
    }

    @Test(arguments: views)
    func stressLabelsAreNotAPerfectLattice(camera: GlobeCamera) {
        let points = StressScene.labelPlaces(for: camera, in: viewport)
            .compactMap { camera.screenPoint(of: $0, in: viewport) }
        // A lattice of 5 by 8 would have 5 values of x and 8 of y.
        #expect(Set(points.map { $0.x.rounded() }).count > 10)
        #expect(Set(points.map { $0.y.rounded() }).count > 16)
    }
}
