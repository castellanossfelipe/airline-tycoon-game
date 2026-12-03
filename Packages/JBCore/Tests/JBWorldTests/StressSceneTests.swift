import Foundation
import Testing
import JBGeo
import JBWorld

private func world() throws -> [Airport] {
    try AirportsFile.decode(builtWorldFile("airports.json"))
}

@Test func stressSceneHasExactlySixtyArcs() throws {
    #expect(StressScene.make(airports: try world()).arcs.count == 60)
}

@Test func stressArcsAreAllBetweenDistinctRealAirports() throws {
    let airports = try world()
    let known = Set(airports.map(\.id))
    let arcs = StressScene.make(airports: airports).arcs
    for arc in arcs {
        #expect(arc.from != arc.to)
        #expect(known.contains(arc.from) && known.contains(arc.to))
    }
    #expect(Set(arcs.map { [$0.from.code, $0.to.code] }).count == arcs.count)
}

@Test func stressSceneIsTheSameForTheSameWorld() throws {
    let airports = try world()
    let scene = StressScene.make(airports: airports)
    #expect(StressScene.make(airports: airports) == scene)
    // Pairs go by ID order, so the order of the file does not matter.
    #expect(StressScene.make(airports: airports.reversed()) == scene)
}

@Test func stressSceneHasADotForEveryAirport() throws {
    let airports = try world()
    let dots = StressScene.make(airports: airports).dots
    #expect(dots.count == airports.count)
    #expect(Set(dots.map(\.airport)) == Set(airports.map(\.id)))
}

@Test func stressSceneUsesEveryDotKind() throws {
    let kinds = Set(StressScene.make(airports: try world()).dots.map(\.kind))
    #expect(kinds == [.other, .yours, .selected])
}

@Test func stressSceneHasAnArcAcrossTheAntimeridian() throws {
    let airports = try world()
    let byID = Dictionary(uniqueKeysWithValues: airports.map { ($0.id, $0) })
    let arcs = StressScene.make(airports: airports).arcs
    // The short way round crosses 180° when the longitudes are more than 180° apart.
    let crossing = arcs.filter {
        guard let a = byID[$0.from], let b = byID[$0.to] else { return false }
        return abs(a.lonDeg - b.lonDeg) > 180
    }
    #expect(!crossing.isEmpty)
}

@Test func stressSceneHasNoLabelsYet() throws {
    #expect(StressScene.make(airports: try world()).labels.isEmpty)
}
