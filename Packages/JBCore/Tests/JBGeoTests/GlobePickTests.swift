import Foundation
import Testing
import JBGeo

/// Looking straight down on 0°N 0°E, with a globe 200 pt in radius in the middle of the view.
private let camera = GlobeCamera(centre: LatLon(latDeg: 0, lonDeg: 0))
private let viewport = GlobeViewport(width: 400, height: 800, globeRadius: 200)
private let touch = ScreenPoint(x: 200, y: 400)

/// A candidate drawn `points` to the right of the touch.
private func candidate(_ id: String, at points: Double, weight: Double = 1) -> PickCandidate<String> {
    PickCandidate(id: id, place: LatLon(latDeg: 0, lonDeg: asin(points / 200) * 180 / .pi), weight: weight)
}

private func pick(_ candidates: [PickCandidate<String>]) -> String? {
    GlobePick.pick(at: touch, among: candidates, camera: camera, viewport: viewport)
}

/// Systems Detail 16.3, item 1.
struct GlobePickTests {
    @Test func theNearestOfEqualWeightWins() {
        #expect(pick([candidate("far", at: 25), candidate("near", at: -10), candidate("mid", at: 18)]) == "near")
    }

    /// Scores 20 ÷ 1 = 20 and 27 ÷ 1.5 = 18.
    @Test func aFartherAirportWithAHigherWeightBeatsANearerOne() {
        #expect(pick([candidate("near", at: 20), candidate("yours", at: 27, weight: 1.5)]) == "yours")
    }

    /// Scores 17 ÷ 1 = 17 and 27 ÷ 1.5 = 18.
    @Test func aHigherWeightDoesNotWinFromTooFar() {
        #expect(pick([candidate("near", at: 17), candidate("yours", at: 27, weight: 1.5)]) == "near")
    }

    /// The 30 pt is a distance on the screen, which no weight shortens.
    @Test func noCandidateWithinThirtyPointsPicksNothing() {
        #expect(pick([candidate("a", at: 31), candidate("b", at: -40, weight: 1.5)]) == nil)
        #expect(pick([]) == nil)
        #expect(pick([candidate("a", at: 29.9)]) == "a")
    }

    @Test func anAirportOnTheFarSideIsNotDrawnAndNotPicked() {
        let behind = PickCandidate(id: "behind", place: LatLon(latDeg: 0, lonDeg: 180), weight: 1.5)
        #expect(pick([behind]) == nil)
    }
}
