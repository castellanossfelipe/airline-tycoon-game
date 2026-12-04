import Foundation
import Testing
import JBGeo

// Systems Detail 16.3 items 1 and 2 (the pick and "Also here"), item 3 (where the snap name floats) and 16.2
// item 3 (new names fade in over 0.12 s). Worked by hand; never edit the numbers to suit the code.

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

private func alsoHere(_ candidates: [PickCandidate<String>]) -> [String] {
    GlobePick.alsoHere(at: touch, among: candidates, camera: camera, viewport: viewport)
}

// MARK: - Also here

/// Scores (distance ÷ weight): a 10, b 12, f 24 ÷ 1.5 = 16, c 18, d 22, e 26.
private let crowd = [
    candidate("e", at: 26), candidate("c", at: 18), candidate("a", at: -10), candidate("d", at: -22),
    candidate("f", at: 24, weight: 1.5), candidate("b", at: 12),
]

@Test func alsoHereOffersUpToThreeBestFirst() {
    #expect(pick(crowd) == "a")
    // d and e, the fourth and fifth, are left out.
    #expect(alsoHere(crowd) == ["b", "f", "c"])
}

@Test func alsoHereIsEmptyWhenNothingElseIsWithin30Points() {
    #expect(alsoHere([candidate("a", at: 10), candidate("far", at: 31)]).isEmpty)
    #expect(alsoHere([candidate("a", at: 10)]).isEmpty)
    #expect(alsoHere([]).isEmpty)
}

@Test func alsoHereNeverIncludesAnUnchartedCity() {
    // The shell builds the candidates from the airports that are drawn: an uncharted one, 12 pt from
    // the touch, is never among them, so neither the pick nor a chip can be it.
    let offsets: [String: Double] = ["near": 10, "uncharted": 12, "town": 14, "charted": 20]
    func input(_ id: String, _ state: ReachState, town: Bool = false) -> DotInput {
        DotInput(id: id, point: ScreenPoint(x: 200 + (offsets[id] ?? 0), y: 400), depth: 1, isTown: town, population: 1,
                 state: state, isYours: false, inReach: false)
    }
    let inputs = [input("near", .charted), input("uncharted", .uncharted), input("town", .charted, town: true),
                  input("charted", .justBeyond)]
    let drawn = Set(GlobeDots.pickable(from: inputs))
    let candidates = (offsets.keys.sorted()).filter { drawn.contains($0) }
        .map { candidate($0, at: offsets[$0] ?? 0) }
    #expect(pick(candidates) == "near")
    #expect(!alsoHere(candidates).contains("uncharted"))
    #expect(alsoHere(candidates) == ["charted"])
}

@Test func theChipsAndThePickComeFromOneRanking() {
    let scenes: [[PickCandidate<String>]] = [
        crowd,
        // Two at the same score: the first given wins, the other is the first chip.
        [candidate("x", at: 15), candidate("y", at: -15), candidate("z", at: 5, weight: 0.5)],
        [candidate("only", at: 3)],
        [],
    ]
    for scene in scenes {
        let ranking = GlobePick.ranked(at: touch, among: scene, camera: camera, viewport: viewport)
        #expect(pick(scene) == ranking.first)
        #expect(alsoHere(scene) == Array(ranking.dropFirst().prefix(3)))
    }
    // The tie: x and y both score 15; z scores 5 ÷ 0.5 = 10 and so leads.
    let tied = GlobePick.ranked(at: touch, among: scenes[1], camera: camera, viewport: viewport)
    #expect(tied == ["z", "x", "y"])
}

@Test func anAirportOnTheFarSideIsNeverAChip() {
    let behind = PickCandidate(id: "behind", place: LatLon(latDeg: 0, lonDeg: 180), weight: 1.5)
    #expect(alsoHere([candidate("a", at: 10), behind]).isEmpty)
}

// MARK: - The snap name above the thumb

private func chip(_ x: Double, _ y: Double, width: Double = 100, screen: Double = 390,
                  inset: Double = 59) -> ScreenPoint {
    FingerChipPlacement.position(finger: ScreenPoint(x: x, y: y), chipWidth: width, screenWidth: screen,
                                 topInset: inset)
}

@Test func snapNameFloats64PointsAboveTheThumb() {
    #expect(chip(200, 400) == ScreenPoint(x: 200, y: 336))
}

@Test func snapNameGoesBelowTheThumbNearTheTopEdge() {
    // Above would be 120 - 64 = 56, under the top inset 59 + 24 = 83: below, at 120 + 64.
    #expect(chip(200, 120) == ScreenPoint(x: 200, y: 184))
    // Exactly at 83 it still stays above; just under it, it goes below.
    #expect(chip(200, 147) == ScreenPoint(x: 200, y: 83))
    #expect(chip(200, 146.9) == ScreenPoint(x: 200, y: 210.9))
}

@Test func snapNameStaysInsideTheScreenWidth() {
    // A chip 100 wide keeps 8 pt clear of each side: its middle stays between 58 and 332.
    #expect(chip(10, 400).x == 58)
    #expect(chip(380, 400).x == 332)
    // One wider than the screen sits in the middle of the room it has, at half its width plus 8.
    #expect(chip(200, 400, width: 500).x == 258)
}

// MARK: - New names fade in

@Test func newNameFadesInOver0_12Seconds() {
    #expect(NameFade.opacity(ageSeconds: 0, reduceMotion: false) == 0)
    #expect(NameFade.opacity(ageSeconds: -1, reduceMotion: false) == 0)
    #expect(abs(NameFade.opacity(ageSeconds: 0.06, reduceMotion: false) - 0.5) < 1e-12)
    #expect(NameFade.opacity(ageSeconds: 0.12, reduceMotion: false) == 1)
    #expect(NameFade.opacity(ageSeconds: 5, reduceMotion: false) == 1)
}

@Test func withReduceMotionANewNameIsFullyOpaqueAtOnce() {
    #expect(NameFade.opacity(ageSeconds: 0, reduceMotion: true) == 1)
    #expect(NameFade.opacity(ageSeconds: 0.06, reduceMotion: true) == 1)
}
