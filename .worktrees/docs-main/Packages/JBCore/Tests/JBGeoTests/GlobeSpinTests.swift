import Foundation
import Testing
import JBGeo

/// An iPhone 13 in portrait.
private let viewport = GlobeViewport(width: 390, height: 844, globeRadius: 187)

/// A tenth of the view's width.
private let width = 39.0
private let period = 8.0

private func camera(_ latDeg: Double, _ lonDeg: Double, zoom: Double = 1) -> GlobeCamera {
    GlobeCamera(centre: LatLon(latDeg: latDeg, lonDeg: lonDeg), zoom: zoom)
}

/// How far left or right of the screen middle the place that started there is now, in points.
private func travel(from start: GlobeCamera, to now: GlobeCamera) throws -> Double {
    let point = try #require(now.screenPoint(of: start.centre, in: viewport))
    return abs(point.x - viewport.width / 2)
}

/// Degrees east from one longitude to another, the short way round.
private func degreesEast(from: GlobeCamera, to: GlobeCamera) -> Double {
    remainder(to.centre.lonDeg - from.centre.lonDeg, 360)
}

private enum Motion: CaseIterable {
    case turn, sway

    func spin(from camera: GlobeCamera) -> GlobeSpin {
        switch self {
        case .turn: GlobeSpin(turningAt: 40, from: camera, in: viewport)
        case .sway: GlobeSpin(swayingBy: width, everySeconds: period, from: camera, in: viewport)
        }
    }
}

struct GlobeSpinTests {
    @Test(arguments: [(0.0, 1.0), (40.0, 4.0), (65.0, 5.1), (60.0, 6.0), (0.0, 10.0)])
    func spinMovesTheMiddleAtTheSameScreenSpeedAtEveryZoom(latDeg: Double, zoom: Double) throws {
        let start = camera(latDeg, 10, zoom: zoom)
        var now = start
        var spin = GlobeSpin(turningAt: 40, from: start, in: viewport)
        spin.advance(&now, by: 0.1)
        #expect(abs(try travel(from: start, to: now) - 4) < 0.01)
    }

    @Test(arguments: Motion.allCases)
    private func oneLongSpinStepEqualsManyShortOnes(motion: Motion) {
        let start = camera(65, 10, zoom: 5.1)
        var inOne = start
        var one = motion.spin(from: start)
        one.advance(&inOne, by: 3)
        var inMany = start
        var many = motion.spin(from: start)
        for _ in 1...180 { many.advance(&inMany, by: 1.0 / 60) }
        #expect(abs(degreesEast(from: start, to: inOne)) > 0.1)
        #expect(abs(degreesEast(from: inOne, to: inMany)) < 1e-9)
    }

    @Test(arguments: Motion.allCases)
    private func spinKeepsLatitudeAndZoom(motion: Motion) {
        let start = camera(60, 10, zoom: 6)
        var now = start
        var spin = motion.spin(from: start)
        for _ in 1...90 { spin.advance(&now, by: 1.0 / 60) }
        #expect(abs(degreesEast(from: start, to: now)) > 0.1)
        #expect(now.centre.latDeg == 60)
        #expect(now.zoom == 6)
    }

    @Test func spinWrapsAtTheAntimeridian() throws {
        let start = camera(0, 179.9)
        var now = start
        var spin = GlobeSpin(turningAt: 40, from: start, in: viewport)
        // Three seconds are 120 pt, which is about 37° at the middle: across, whichever way it turns.
        var longitudes: [Double] = []
        for _ in 1...180 {
            spin.advance(&now, by: 1.0 / 60)
            longitudes.append(now.centre.lonDeg)
        }
        #expect(longitudes.allSatisfy { $0 >= -180 && $0 < 180 })
        var other = camera(0, -179.9)
        var back = GlobeSpin(turningAt: -40, from: other, in: viewport)
        back.advance(&other, by: 3)
        #expect(other.centre.lonDeg >= -180 && other.centre.lonDeg < 180)
        // One of the two went over the line.
        #expect(now.centre.lonDeg < 0 || other.centre.lonDeg > 0)
    }

    @Test(arguments: Motion.allCases)
    private func noElapsedTimeDoesNotMoveTheCamera(motion: Motion) {
        let start = camera(65, 10, zoom: 5.1)
        var now = start
        var spin = motion.spin(from: start)
        spin.advance(&now, by: 0)
        #expect(now == start)
    }

    @Test(arguments: [(0.0, 4.0), (65.0, 5.1), (60.0, 6.0), (0.0, 10.0)])
    func swayNeverGoesFurtherThanItsWidthFromItsStart(latDeg: Double, zoom: Double) throws {
        let start = camera(latDeg, 10, zoom: zoom)
        var now = start
        var spin = GlobeSpin(swayingBy: width, everySeconds: period, from: start, in: viewport)
        var furthestEast = 0.0
        var furthestWest = 0.0
        // Two periods, in frames.
        for _ in 1...960 {
            spin.advance(&now, by: 1.0 / 60)
            let east = degreesEast(from: start, to: now)
            let points = try travel(from: start, to: now)
            if east > 0 { furthestEast = max(furthestEast, points) } else { furthestWest = max(furthestWest, points) }
        }
        // It goes the whole width both ways, and no further.
        for furthest in [furthestEast, furthestWest] {
            #expect(furthest <= width + 0.01)
            #expect(furthest > width - 0.1)
        }
    }

    @Test func swayComesBackThroughItsStart() {
        let start = camera(65, 10, zoom: 5.1)
        var now = start
        var spin = GlobeSpin(swayingBy: width, everySeconds: period, from: start, in: viewport)
        spin.advance(&now, by: period / 4)
        #expect(abs(degreesEast(from: start, to: now)) > 1)
        spin.advance(&now, by: period / 4)
        #expect(abs(degreesEast(from: start, to: now)) < 1e-9)
        spin.advance(&now, by: period / 2)
        #expect(abs(degreesEast(from: start, to: now)) < 1e-9)
    }

    @Test func swayAcrossTheAntimeridianTakesTheShortWay() {
        let start = camera(0, 179.9, zoom: 4)
        var now = start
        var spin = GlobeSpin(swayingBy: width, everySeconds: period, from: start, in: viewport)
        var previous = start
        var crossed = false
        for _ in 1...480 {
            spin.advance(&now, by: 1.0 / 60)
            #expect(now.centre.lonDeg >= -180 && now.centre.lonDeg < 180)
            // No frame jumps the long way round.
            #expect(abs(degreesEast(from: previous, to: now)) < 0.1)
            crossed = crossed || now.centre.lonDeg < 0
            previous = now
        }
        #expect(crossed)
    }
}
