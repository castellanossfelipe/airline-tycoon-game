import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

// S1.6d T1: the light answers "where can this plane go next?" (Systems Detail 16.2 item 7, 4.1). It is measured
// from the line's last good stop and a city lights only if the plane flies there and back; the number is the
// worse way's gap. Charting (4.5) still counts outbound only. The numbers are from the doc: New York–Gander
// reads "+511 km", not "+18 km" (the way back is 510.7 km short; outbound it is 17.52 km, from
// `charting_golden.json`). Never edit them to suit the code.

private let halifax = AirportID("CYHZ")
private let shannon = AirportID("EINN")
private let narsarsuaq = AirportID("BGBW")

private func line(_ stops: AirportID...) -> Planning {
    var planning = Planning()
    planning.select(stops[0])
    planning.finish(.init(from: stops[0], to: stops[stops.count - 1], via: Array(stops.dropFirst().dropLast())))
    return planning
}

@Test func newYorkGanderReadsTheWorseWay() throws {
    let world = try builtWorld()
    let reach = Engine.planningReach(from: newYork, spec: .startingDakota, world: world)
    #expect(reach.justBeyond[gander].flatMap(GapText.text) == "+511 km")
    // Still a just-beyond ring, not dropped, though the way back is more than 25% short.
    #expect(!reach.inReach.contains(gander))
    #expect(reach.justBeyond[gander] != nil)
}

@Test func aCityThatOnlyWorksOutboundIsNotLit() throws {
    let world = try builtWorld()
    // From Gander, Narsarsuaq is in range outbound and the band holds that way, but the way back is 87 km short.
    let reach = Engine.planningReach(from: gander, spec: .startingDakota, world: world)
    #expect(!reach.inReach.contains(narsarsuaq))
    guard case .km(let gapKm)? = reach.justBeyond[narsarsuaq] else {
        Issue.record("Narsarsuaq should be just beyond by km: \(String(describing: reach.justBeyond[narsarsuaq]))")
        return
    }
    #expect(abs(gapKm - 87) <= 1)
    // A city that works both ways is lit.
    #expect(reach.inReach.contains(halifax))
}

@Test func everyLitCityWorksBothWays() throws {
    let world = try builtWorld()
    let stats = try #require(DesignRules.stats(of: .startingDakota, in: world.planes))
    for origin in [newYork, halifax, gander] {
        let reach = Engine.planningReach(from: origin, spec: .startingDakota, world: world)
        let from = try #require(world.airport(origin))
        for id in reach.inReach {
            let to = try #require(world.airport(id))
            #expect(LegRules.check(from: from, to: to, stats: stats, wind: world.wind).works)
            #expect(LegRules.check(from: to, to: from, stats: stats, wind: world.wind).works)
        }
    }
}

@Test func chartingStillCountsOutboundOnly() throws {
    // The S1.6a charting golden does not move: Gander is 17.52 km short of New York for the stock Dakota.
    let world = try builtWorld()
    let result = Charting.compute(reached: [newYork], specs: [.startingDakota], world: world, wind: world.wind)
    guard case .km(let gapKm)? = result.justBeyond[gander] else {
        Issue.record("Gander is not just beyond by km: \(String(describing: result.justBeyond[gander]))")
        return
    }
    #expect(abs(gapKm - 17.52) <= 0.5)
    // A city that works out and not back is still charted: from Gander, Narsarsuaq is band-blocked outbound only.
    let fromGander = Charting.compute(reached: [gander], specs: [.startingDakota], world: world, wind: world.wind)
    #expect(fromGander.justBeyond[narsarsuaq] == .band)
}

// MARK: - From where

@Test func lightIsMeasuredFromTheLastGoodStop() throws {
    let state = GameState.newGame()
    let world = try builtWorld()
    #expect(line(newYork, halifax).lightOrigin(in: state, world: world) == halifax)
    #expect(line(newYork, halifax, gander).lightOrigin(in: state, world: world) == gander)
    // With no line it is the selected airport; with nothing selected, nothing.
    var selected = Planning()
    selected.select(newYork)
    #expect(selected.lightOrigin(in: state, world: world) == newYork)
    #expect(Planning().lightOrigin(in: state, world: world) == nil)
}

@Test func lightStaysAtTheLastGoodStopWhenTheLastLegFails() throws {
    let state = GameState.newGame()
    let world = try builtWorld()
    // Halifax–Shannon is out of range for a Dakota: the line is drawn, the light stays at Halifax.
    #expect(line(newYork, halifax, shannon).lightOrigin(in: state, world: world) == halifax)
    // New York–Gander fails the way back: the light stays at New York.
    #expect(line(newYork, gander).lightOrigin(in: state, world: world) == newYork)
}

@Test func theRingIsMeasuredFromTheLastGoodStop() throws {
    let state = GameState.newGame()
    let world = try builtWorld()
    let ring = line(newYork, halifax).ringKm(in: state, world: world)
    var fromHalifax = Planning()
    fromHalifax.select(halifax)
    #expect(ring == fromHalifax.ringKm(in: state, world: world))
    #expect(!ring.isEmpty)
}
