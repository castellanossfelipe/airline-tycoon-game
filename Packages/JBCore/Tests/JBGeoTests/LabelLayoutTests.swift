import Foundation
import Testing
import JBGeo

// The scenes in this file were worked by hand from Systems Detail 16.2 (items 2, 3 and 5) and the
// spot geometry Opus decided for T2, before `LabelLayout` existed. The rects and spots below are
// what the rules give on paper. Never edit these numbers to suit the code.
//
// Geometry used throughout (screen 390 x 844, y down; a name is 60 x 14, a dot's square has a
// radius of 2, so 4 x 4):
//   a name's rect sits 3 pt from the dot's edge, so for a dot at (px, py)
//     right : x = px + 2 + 3,          y = py - 7
//     left  : x = px - 2 - 3 - width,  y = py - 7
//     above : x = px - width / 2,      y = py - 2 - 3 - 14
//     below : x = px - width / 2,      y = py + 2 + 3
//   two shapes collide when the gap between them is under 4 pt (a gap of exactly 4 is fine);
//   a name must also keep 4 pt from the screen edge and from every keep-out rectangle.
// For a dot at (200, 400): right (205, 393), left (135, 393), above (170, 381), below (170, 405).

private let screen = ScreenRect(x: 0, y: 0, width: 390, height: 844)

private func candidate(_ id: String, _ kind: LabelKind = .yours, at point: (Double, Double), sortKey: Double = 0,
                       depth: Double = 1, width: Double = 60, height: Double = 14) -> LabelCandidate {
    LabelCandidate(id: id, kind: kind, sortKey: sortKey, point: ScreenPoint(x: point.0, y: point.1),
                   depth: depth, width: width, height: height, dotRadius: 2)
}

private func place(_ candidates: [LabelCandidate], zoom: Double = 2, keepOut: [ScreenRect] = [],
                   previous: [String: LabelSpot] = [:], speed: Double = 0) -> [PlacedLabel] {
    LabelLayout.place(candidates: candidates, zoom: zoom, screen: screen, keepOut: keepOut,
                      previous: previous, cameraSpeedPtPerSec: speed)
}

private func rect(_ x: Double, _ y: Double, _ width: Double = 60, _ height: Double = 14) -> ScreenRect {
    ScreenRect(x: x, y: y, width: width, height: height)
}

/// Collide when the gap between them is under `padding` on both axes.
private func collides(_ a: ScreenRect, _ b: ScreenRect, padding: Double = 4) -> Bool {
    max(b.x - (a.x + a.width), a.x - (b.x + b.width)) < padding
        && max(b.y - (a.y + a.height), a.y - (b.y + b.height)) < padding
}

private func dotSquare(_ c: LabelCandidate) -> ScreenRect {
    rect(c.point.x - c.dotRadius, c.point.y - c.dotRadius, 2 * c.dotRadius, 2 * c.dotRadius)
}

// MARK: - The hand-worked scene

/// Zoom 2, at rest, nothing placed before. Ranked: S (selected), J (just beyond), Y (yours),
/// G (gateway), R (rest).
///   S (200,400): nothing placed yet, so right: (205,393).
///   J (230,400): right (235,393) overlaps S's name; left (165,393) overlaps S's name and dot;
///     above (200,381) and below (200,405) overlap S's name by 2 pt or more. No name.
///   Y (200,430): right (205,423); S's name ends at y 407, a gap of 16. Placed.
///   G (120,400), 50 wide: right (125,393), 23 pt from S's dot. Placed.
///   R (250,440): right (255,433) and left (185,433) overlap Y's name, above (220,421) overlaps it;
///     below (220,445) is 8 pt under it. Placed below.
private let golden = [
    candidate("S", .selected, at: (200, 400)),
    candidate("J", .justBeyond, at: (230, 400)),
    candidate("Y", .yours, at: (200, 430)),
    candidate("G", .gateway, at: (120, 400), sortKey: 3, width: 50),
    candidate("R", .rest, at: (250, 440)),
]

private let goldenPlaced = [
    PlacedLabel(id: "S", spot: .right, rect: rect(205, 393)),
    PlacedLabel(id: "Y", spot: .right, rect: rect(205, 423)),
    PlacedLabel(id: "G", spot: .right, rect: rect(125, 393, 50)),
    PlacedLabel(id: "R", spot: .below, rect: rect(220, 445)),
]

@Test func sameViewGivesSameLayout() {
    #expect(place(golden) == goldenPlaced)
    #expect(place(golden) == goldenPlaced)
    #expect(place(golden.reversed()) == goldenPlaced)
}

@Test func noNameIsAddedWhileCameraMoves() {
    // Only S was named before; at 40 pt/s nothing else may join it, though there is room for Y, G and R.
    #expect(place(golden, previous: ["S": .right], speed: 40) == [goldenPlaced[0]])
    // Nothing named before: nothing is named.
    #expect(place(golden, speed: 40).isEmpty)
}

// MARK: - Order and spots

@Test func candidateOrderFollowsTheSpec() {
    // One of each kind, far apart so every name fits. Given in a scrambled order.
    let kinds: [LabelKind] = [.selected, .snapTarget, .justBeyond, .yours, .historyMarker, .gateway, .crossroads,
                              .rest, .town]
    var spread: [LabelCandidate] = []
    for (index, kind) in kinds.enumerated() {
        let x: Double = index.isMultiple(of: 2) ? 100 : 250
        let y: Double = 100 + Double(index) * 60
        spread.append(candidate(String(describing: kind), kind, at: (x, y)))
    }
    let shuffled = [spread[4], spread[8], spread[1], spread[6], spread[0], spread[3], spread[7], spread[2], spread[5]]
    let placed = place(shuffled, zoom: 4)
    #expect(placed.map(\.id) == kinds.map { String(describing: $0) })
}

@Test func withinAKindTheBiggerSortKeyGoesFirstThenID() {
    let placed = place([
        candidate("n", at: (100, 100), sortKey: 5),
        candidate("z", at: (100, 200), sortKey: 9),
        candidate("m", at: (100, 300), sortKey: 9),
    ])
    #expect(placed.map(\.id) == ["m", "z", "n"])
}

@Test func townsAreCandidatesOnlyFromZoom4() {
    let town = [candidate("T", .town, at: (200, 400))]
    #expect(place(town, zoom: 3.99).isEmpty)
    #expect(place(town, zoom: 4.0) == [PlacedLabel(id: "T", spot: .right, rect: rect(205, 393))])
}

@Test func spotsAreTriedRightLeftAboveBelow() {
    let one = [candidate("A", at: (200, 400))]
    // One small blocker 3 pt from each spot, so it blocks that spot and no other:
    // right (205..265, 393..407), left (135..195, 393..407), above (170..230, 381..395), below (170..230, 405..419).
    let right = rect(268, 393, 20, 14)
    let left = rect(112, 393, 20, 14)
    let above = rect(170, 364, 60, 14)
    let below = rect(170, 422, 60, 14)
    #expect(place(one).first == PlacedLabel(id: "A", spot: .right, rect: rect(205, 393)))
    #expect(place(one, keepOut: [right]).first == PlacedLabel(id: "A", spot: .left, rect: rect(135, 393)))
    #expect(place(one, keepOut: [right, left]).first == PlacedLabel(id: "A", spot: .above, rect: rect(170, 381)))
    #expect(place(one, keepOut: [right, left, above]).first == PlacedLabel(id: "A", spot: .below, rect: rect(170, 405)))
    #expect(place(one, keepOut: [right, left, above, below]).isEmpty)
}

@Test func aNameWithNoFreeSpotIsSkippedAndTheNextIsStillTried() {
    // A's four spots all lie inside x 135 to 265, y 381 to 419.
    let placed = place([
        candidate("A", .selected, at: (200, 400)),
        candidate("B", .yours, at: (60, 100)),
    ], keepOut: [rect(135, 381, 130, 45)])
    #expect(placed == [PlacedLabel(id: "B", spot: .right, rect: rect(65, 93))])
}

// MARK: - Stillness at rest

@Test func previouslyPlacedNameTriesItsOldSpotFirst() {
    let one = [candidate("A", at: (200, 400))]
    // Right is free, but the name was below.
    #expect(place(one, previous: ["A": .below]).first == PlacedLabel(id: "A", spot: .below, rect: rect(170, 405)))
}

@Test func whenItsOldSpotCollidesAPlacedNameTriesRightLeftAboveBelow() {
    let one = [candidate("A", at: (200, 400))]
    // Old spot below blocked (keep-out y 420 to 440); right is free.
    #expect(place(one, keepOut: [rect(150, 420, 100, 20)], previous: ["A": .below]).first?.spot == .right)
    // Old spot above blocked, and right blocked (keep-out x 200 to 270, y 381 to 407); left (135, 393)
    // is 5 pt clear of it.
    #expect(place(one, keepOut: [rect(200, 381, 70, 26)], previous: ["A": .above]).first
        == PlacedLabel(id: "A", spot: .left, rect: rect(135, 393)))
}

@Test func placedNameKeepsItsSpotUnlessItCollides() {
    // The view shifts by 1 pt: the name stays on the left, where it was.
    let shifted = [candidate("A", at: (201, 401))]
    #expect(place(shifted, previous: ["A": .left]).first == PlacedLabel(id: "A", spot: .left, rect: rect(136, 394)))
}

@Test func atRestTheTwelveGoByRankNotByWhoWasThereFirst() {
    var candidates = (1...12).map { candidate(String(format: "c%02d", $0), at: (100, 40 + 50 * Double($0 - 1)),
                                              sortKey: Double(100 - $0)) }
    candidates.append(candidate("new", at: (250, 400), sortKey: 200))
    let previous = Dictionary(uniqueKeysWithValues: (1...12).map { (String(format: "c%02d", $0), LabelSpot.right) })
    let ids = place(candidates, previous: previous).map(\.id)
    #expect(ids == ["new"] + (1...11).map { String(format: "c%02d", $0) })
}

// MARK: - Stillness while moving

@Test func atExactly20PointsPerSecondNamesCanStillBeAdded() {
    let one = [candidate("A", at: (200, 400))]
    #expect(place(one, speed: 20).count == 1)
    #expect(place(one, speed: 20.5).isEmpty)
}

@Test func whileMovingAPlacedNameKeepsItsSpotIfNothingCollides() {
    let one = [candidate("A", at: (200, 400))]
    #expect(place(one, previous: ["A": .below], speed: 30)
        == [PlacedLabel(id: "A", spot: .below, rect: rect(170, 405))])
}

@Test func whileMovingACollidingNameIsRemovedNotMoved() {
    let one = [candidate("A", at: (200, 400))]
    // Its old spot, right, is now blocked; left is free, but names are only removed while moving.
    #expect(place(one, keepOut: [rect(205, 393)], previous: ["A": .right], speed: 30).isEmpty)
}

@Test func whileMovingAPlacedNameLeavingTheScreenIsRemoved() {
    // Right spot would run past the screen edge: x 385 to 445.
    #expect(place([candidate("A", at: (380, 400))], previous: ["A": .right], speed: 30).isEmpty)
}

// MARK: - Limits

@Test func atMostTwelveNamesOnScreen() {
    let many = (0..<15).map { candidate(String(format: "c%02d", $0), at: (100, 40 + 50 * Double($0)),
                                        sortKey: Double(100 - $0)) }
    let ids = place(many).map(\.id)
    #expect(ids == (0..<12).map { String(format: "c%02d", $0) })
}

@Test func noNameWithin15DegreesOfTheRim() {
    // 75 degrees from the view's centre is a depth (its cosine) of 0.2588190451...; 75 exactly gets no name.
    #expect(place([candidate("A", at: (200, 400), depth: 0.2589)]).count == 1)
    #expect(place([candidate("A", at: (200, 400), depth: 0.2588)]).isEmpty)
    #expect(place([candidate("A", at: (200, 400), depth: LabelLayout.rimDepth)]).isEmpty)
}

@Test func aPointOnTheFarSideIsNeverNamed() {
    // The far-side dot is not drawn, so it is no name's neighbour either: A takes its usual spot.
    let placed = place([
        candidate("far", .selected, at: (230, 400), depth: -0.5),
        candidate("A", .yours, at: (230, 400)),
    ])
    #expect(placed == [PlacedLabel(id: "A", spot: .right, rect: rect(235, 393))])
}

@Test func aRimZoneDotIsDrawnSoItBlocksButIsNotNamed() {
    // R is 80 degrees from the view's centre (depth 0.1736, above 0 and under rimDepth): drawn, not named.
    // B ranks below it. B's right spot (205 to 265) lies over R's dot (228 to 232), so B goes left.
    let placed = place([
        candidate("R", .selected, at: (230, 400), depth: 0.1736),
        candidate("B", .yours, at: (200, 400)),
    ])
    #expect(placed == [PlacedLabel(id: "B", spot: .left, rect: rect(135, 393))])
}

// MARK: - Collisions

@Test func lowerRankedDotDoesNotBlockAName() {
    // B's dot (228 to 232) lies under A's right-hand name (205 to 265), but B ranks lower.
    let placed = place([candidate("A", .selected, at: (200, 400)), candidate("B", .yours, at: (230, 400))])
    #expect(placed.first == PlacedLabel(id: "A", spot: .right, rect: rect(205, 393)))
}

@Test func namesNeverOverlapEachOtherOrHigherRankedDots() {
    // A named at (205,393). B at (230,400) has all four spots on A's name or dot: B gets no name.
    let placed = place([candidate("A", .selected, at: (200, 400)), candidate("B", .yours, at: (230, 400))])
    #expect(placed.map(\.id) == ["A"])
    // And in a crowd of 40, nothing placed is nearer than 4 pt to another name or a higher-ranked dot.
    var crowd: [LabelCandidate] = []
    for i in 0..<40 {
        let x = Double((i * 53) % 340) + 20
        let y = Double((i * 97) % 780) + 20
        crowd.append(candidate(String(format: "c%02d", i), at: (x, y), sortKey: Double(100 - i)))
    }
    let result = place(crowd)
    var rank: [String: Int] = [:]
    for (index, c) in crowd.enumerated() { rank[c.id] = index }
    for (i, a) in result.enumerated() {
        for b in result[(i + 1)...] { #expect(!collides(a.rect, b.rect)) }
        for other in crowd where other.id != a.id && rank[other.id]! < rank[a.id]! {
            #expect(!collides(a.rect, dotSquare(other)))
        }
        // Its own dot is never a collision, and the gap to it is the spot's 3 pt.
        let own = dotSquare(crowd[rank[a.id]!])
        let gaps: [Double] = [a.rect.x - (own.x + own.width), own.x - (a.rect.x + a.rect.width),
                              a.rect.y - (own.y + own.height), own.y - (a.rect.y + a.rect.height)]
        #expect(gaps.max() == 3)
    }
}

@Test func paddingIs4PointsSoAGapOf3Collides() {
    // A at (200,400) names right: x 205 to 265. B's left-hand spot would end where A's name begins.
    // B at (333,400): left spot x 268 to 328, a gap of 3: it collides; right runs off the screen, so above.
    let near = place([candidate("A", .selected, at: (200, 400)), candidate("B", .yours, at: (333, 400))])
    #expect(near.last == PlacedLabel(id: "B", spot: .above, rect: rect(303, 381)))
    // B at (334,400): left spot x 269 to 329, a gap of 4: fine.
    let apart = place([candidate("A", .selected, at: (200, 400)), candidate("B", .yours, at: (334, 400))])
    #expect(apart.last == PlacedLabel(id: "B", spot: .left, rect: rect(269, 393)))
}

@Test func namesAvoidTheCardAndTheScreenEdge() {
    let one = [candidate("A", at: (200, 400))]
    // The card 3 pt from the right-hand spot (x 205 to 265) collides; 4 pt is fine.
    #expect(place(one, keepOut: [rect(268, 300, 100, 200)]).first?.spot == .left)
    #expect(place(one, keepOut: [rect(269, 300, 100, 200)]).first?.spot == .right)
    // The screen edge: right spot ends at x 387, 3 pt from the edge, collides; 386 is 4 pt, fine.
    #expect(place([candidate("A", at: (322, 400))]).first?.spot == .left)
    #expect(place([candidate("A", at: (321, 400))]).first == PlacedLabel(id: "A", spot: .right, rect: rect(326, 393)))
}

// MARK: - Speed

private func best(of candidates: [LabelCandidate], keepOut: [ScreenRect] = []) -> (time: Duration, named: Int) {
    var best = Duration.seconds(1)
    var named = 0
    for _ in 0..<5 {
        let start = ContinuousClock.now
        let placed = LabelLayout.place(candidates: candidates, zoom: 5, screen: screen, keepOut: keepOut,
                                       previous: [:], cameraSpeedPtPerSec: 0)
        best = min(best, ContinuousClock.now - start)
        named = placed.count
    }
    return (best, named)
}

/// Spread over the screen: twelve names fit at once and the rest are skipped.
private func spreadCandidates() -> [LabelCandidate] {
    let kinds: [LabelKind] = [.yours, .gateway, .crossroads, .rest, .town]
    var candidates: [LabelCandidate] = []
    for i in 0..<250 {
        let point = ScreenPoint(x: Double((i * 53) % 380) + 5, y: Double((i * 97) % 830) + 5)
        candidates.append(LabelCandidate(id: "c\(i)", kind: kinds[i % 5], sortKey: Double(250 - i), point: point,
                                         depth: 1, width: 60, height: 14, dotRadius: 2))
    }
    return candidates
}

/// The slow case: 250 dots on a 16 x 16 lattice 6.5 pt apart (about 100 x 100 pt) in the screen's top-left
/// corner, so no 60 x 14 name fits between them, and above and left of the lattice are off the screen.
/// Ranks are scattered, so that most spots fail on a higher-ranked dot, the last check. Two keep-out strips
/// (`crowdedKeepOut`) stop the outer names finding room, so far fewer than twelve names are placed and
/// almost no candidate is skipped for the cap.
private func crowdedCandidates() -> [LabelCandidate] {
    var candidates: [LabelCandidate] = []
    for i in 0..<250 {
        let point = ScreenPoint(x: 8 + 6.5 * Double(i % 16), y: 8 + 6.5 * Double(i / 16))
        // 37 and 250 share no factor, so this visits every rank once.
        let rank = (i * 37) % 250
        candidates.append(LabelCandidate(id: "c\(i)", kind: .yours, sortKey: Double(1_000 - rank), point: point,
                                         depth: 1, width: 60, height: 14, dotRadius: 2))
    }
    return candidates
}

private let crowdedKeepOut = [rect(108, 0, 100, 240), rect(0, 108, 240, 100)]

@Test func labelLayoutWithin1msFor250Candidates() {
    let result = best(of: spreadCandidates())
    print("label layout, 250 spread candidates, best of 5: \(result.time), \(result.named) named")
    #if !DEBUG
    #expect(result.time < .milliseconds(1))
    #endif
}

@Test func labelLayoutWithin1msFor250CrowdedCandidates() {
    let result = best(of: crowdedCandidates(), keepOut: crowdedKeepOut)
    print("label layout, 250 crowded candidates, best of 5: \(result.time), \(result.named) named")
    // It is the slow case only if names are tried and fail, not skipped for the cap.
    #expect(result.named > 0 && result.named < LabelLayout.maxNames)
    #if !DEBUG
    #expect(result.time < .milliseconds(1))
    #endif
}
