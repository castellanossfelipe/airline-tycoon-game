import Foundation
import Testing
import JBGeo

// Design Language 3.1, 3.4, 4.2 and Systems Detail 16.2 items 2 and 6: the Era 3 starting palette, how a dot
// looks (shape carries the meaning, light adds emphasis), and the halo under every name. The values are
// the doc's [tune] numbers, pinned so a change to them is a decision.

private func input(_ id: String, state: ReachState = .charted, yours: Bool = false, inReach: Bool = false,
                   selected: Bool = false, beyondForPlane: Bool = false, bandOnly: Bool = false) -> DotInput {
    DotInput(id: id, point: ScreenPoint(x: 100, y: 100), depth: 1, isTown: false, population: 0, state: state,
             isYours: yours, inReach: inReach, isSelected: selected, isJustBeyondForPlane: beyondForPlane,
             isBandOnly: bandOnly)
}

private func look(of input: DotInput, mode: DotMode) -> (DrawnDot, DotLook)? {
    GlobeDots.dots(from: [input], zoom: 2, mode: mode).first.map { ($0, DotLook.of($0)) }
}

@Test func era3PaletteMatchesDesignLanguage42() {
    #expect(Palette.paper.hex == 0xE9DFC7)
    #expect(Palette.sea.hex == 0xD5DDD2)
    #expect(Palette.coastalSea.hex == 0xBFD0C9)
    #expect(Palette.land.hex == 0xE4C56C)
    #expect(Palette.ink.hex == 0x2E2B25)
    #expect(Palette.routeInk.hex == 0x2B4D4B)
    #expect(Palette.graticule.hex == 0x2F6F6B)
    #expect(Palette.graticuleOpacity == 0.45)
    #expect(Palette.coral.hex == 0xC2533A)
    #expect(Palette.coralDark.hex == 0x9E3B26)
    #expect(Palette.lightCore.hex == 0xFFF8E6)
    #expect(Palette.light.hex == 0xFFD27A)
    #expect(Palette.lightHalo.hex == 0xFFB340)
}

@Test(arguments: [Palette.sea, Palette.coastalSea, Palette.land, Palette.paper])
func namesAreReadableOnSeaLandAndPaper(ground: RGB) {
    #expect(Palette.contrastRatio(Palette.ink, ground) >= 4.5)
}

@Test func contrastRatioIsTheWCAGOne() {
    #expect(abs(Palette.contrastRatio(RGB(hex: 0x000000), RGB(hex: 0xFFFFFF)) - 21) < 1e-9)
    #expect(Palette.contrastRatio(Palette.ink, Palette.land) == Palette.contrastRatio(Palette.land, Palette.ink))
}

// MARK: - How a dot looks

@Test func inReachIsASolidLitDotAndJustBeyondIsAnInkRingWithHalfTheHalo() {
    let reach = look(of: input("a", inReach: true), mode: .planning)
    #expect(reach?.0.shape == .solid)
    #expect(reach?.1 == DotLook(fill: .lightCore, stroke: .ink, haloStrength: 1))
    let beyond = look(of: input("b", state: .justBeyond, beyondForPlane: true), mode: .planning)
    #expect(beyond?.0.shape == .openRing)
    #expect(beyond?.1 == DotLook(fill: nil, stroke: .ink, haloStrength: 0.5))
    let band = look(of: input("c", state: .justBeyond, beyondForPlane: true, bandOnly: true), mode: .planning)
    #expect(band?.0.shape == .brokenRing)
    #expect(band?.1 == DotLook(fill: nil, stroke: .ink, haloStrength: 0.5))
}

@Test func everythingElseIsAPrintedDotWithNoHalo() {
    let other = look(of: input("o"), mode: .planning)
    #expect(other?.1.haloStrength == 0)
    #expect(other?.1.fill == .ink || other?.1.fill == .inkQuiet)
    // A just-beyond city across the map, not for this plane, keeps its quiet ring and no light.
    let far = look(of: input("f", state: .justBeyond), mode: .planning)
    #expect(far?.1 == DotLook(fill: nil, stroke: .inkQuiet, haloStrength: 0))
}

@Test func browsingJustBeyondIsInkNotLight() {
    let ring = look(of: input("b", state: .justBeyond, beyondForPlane: true), mode: .browsing)
    #expect(ring?.1.haloStrength == 0)
    #expect(ring?.1.fill == nil)
}

@Test func yourCitiesAreInkDotsByDay() {
    let yours = look(of: input("y", yours: true), mode: .browsing)
    #expect(yours?.1 == DotLook(fill: .ink, stroke: .ink, haloStrength: 0))
}

@Test func noReachLookIsCoral() {
    let modes: [DotMode] = [.browsing, .planning]
    let states: [ReachState] = [.charted, .justBeyond]
    var looks = 0
    for mode in modes {
        for state in states {
            for inReach in [false, true] {
                for beyond in [false, true] {
                    for band in [false, true] {
                        for yours in [false, true] {
                            let dot = input("x", state: state, yours: yours, inReach: inReach, beyondForPlane: beyond,
                                            bandOnly: band)
                            guard let (_, found) = look(of: dot, mode: mode) else { continue }
                            looks += 1
                            for colour in found.colours {
                                #expect(colour != Palette.coral && colour != Palette.coralDark)
                            }
                        }
                    }
                }
            }
        }
    }
    #expect(looks > 20)
}

@Test func theSelectedAirportKeepsItsInkLook() {
    #expect(look(of: input("s", selected: true), mode: .browsing)?.1.fill == .ink)
}

// MARK: - The halo under a name (16.2 item 2)

@Test func nameHaloIs1_5PointsOfPaper() {
    #expect(NameHalo.widthPt == 1.5)
    #expect(NameHalo.colour == Palette.paper)
    #expect(NameHalo.opacity == 0.7)
}
