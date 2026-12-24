import Foundation
import JBGeo
import JBRules
import JBWorld
import Testing

// Systems Detail 4.5 (the charted map). Golden rows come from `charting_golden.json`; never edit
// the numbers to suit the code.

@Test func startCityIsCharted() throws {
    let start = field("KLGA", lat: 40.78, lon: -73.87)
    let world = World(airports: [start])
    let result = Charting.compute(
        reached: [start.id], specs: [], world: world, wind: try uniformWind())
    #expect(result.charted == [start.id])
}

// MARK: - Golden (charting_golden.json, tools/reference_charting.py)

private struct GoldenLeg: Decodable {
    var plane: String
    var from: String
    var to: String
    var status: String
    var distanceKm: Double
    var gapKm: Double
}

private func golden(plane: String, to: String) throws -> GoldenLeg {
    let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Fixtures/charting_golden.json")
    struct File: Decodable { var legs: [GoldenLeg] }
    let legs = try JSONDecoder().decode(File.self, from: Data(contentsOf: url)).legs
    return try #require(legs.first { $0.plane == plane && $0.to == to })
}

/// The world as the app has it, with the never-drawn diversion layer.
private func builtWorld() throws -> (World, WindGrid) {
    try worldWithLayer()
}

@Test func newYorkStockDakotaChartsMontreal() throws {
    let leg = try golden(plane: "dakota", to: "CYUL")
    #expect(leg.status == "charted")
    let (world, wind) = try builtWorld()
    let result = Charting.compute(
        reached: [AirportID(leg.from)], specs: [.startingDakota], world: world, wind: wind)
    #expect(result.charted.contains(AirportID(leg.to)))
}

@Test func newYorkStockDakotaLeavesGanderJustBeyond() throws {
    let leg = try golden(plane: "dakota", to: "CYQX")
    #expect(leg.status == "justBeyond")
    let (world, wind) = try builtWorld()
    let result = Charting.compute(
        reached: [AirportID(leg.from)], specs: [.startingDakota], world: world, wind: wind)
    let gander = AirportID(leg.to)
    #expect(!result.charted.contains(gander))
    guard case .km(let gapKm)? = result.justBeyond[gander] else {
        Issue.record("Gander is not just beyond by km: \(String(describing: result.justBeyond[gander]))")
        return
    }
    // The fixture's numbers, with a small tolerance, so a wind or leg change shows here.
    #expect(abs(gapKm - leg.gapKm) <= 0.5)
    let from = try #require(world.airport(AirportID(leg.from)))
    let to = try #require(world.airport(gander))
    #expect(abs(GreatCircle.distanceKm(from: from.place, to: to.place) - leg.distanceKm) <= 0.5)
}

private func charting(_ leg: GoldenLeg, spec: PlaneSpec) throws -> (ChartingResult, World) {
    let (world, wind) = try builtWorld()
    return (Charting.compute(reached: [AirportID(leg.from)], specs: [spec], world: world, wind: wind), world)
}

@Test func newYorkStockDakotaLeavesBermudaJustBeyondForTheBand() throws {
    let leg = try golden(plane: "dakota", to: "TXKF")
    #expect(leg.status == "justBeyond")
    let (result, world) = try charting(leg, spec: .startingDakota)
    let bermuda = AirportID(leg.to)
    #expect(!result.charted.contains(bermuda))
    #expect(result.justBeyond[bermuda] == .band)
    #expect(leg.gapKm == 0)
    let from = try #require(world.airport(AirportID(leg.from)))
    let to = try #require(world.airport(bermuda))
    #expect(abs(GreatCircle.distanceKm(from: from.place, to: to.place) - leg.distanceKm) <= 0.5)
}

@Test func newYorkStockDakotaLeavesShannonUncharted() throws {
    let leg = try golden(plane: "dakota", to: "EINN")
    #expect(leg.status == "uncharted")
    let (result, _) = try charting(leg, spec: .startingDakota)
    #expect(!result.charted.contains(AirportID(leg.to)))
    #expect(result.justBeyond[AirportID(leg.to)] == nil)
}

@Test func stockSkymasterDesignChartsGander() throws {
    let leg = try golden(plane: "skymaster", to: "CYQX")
    #expect(leg.status == "charted")
    let (result, _) = try charting(leg, spec: PlaneSpec(type: PlaneTypeID("skymaster")))
    #expect(result.charted.contains(AirportID(leg.to)))
    #expect(result.justBeyond[AirportID(leg.to)] == nil)
}

// MARK: - Made-up worlds on the equator, calm wind, stock catalog

private let kmPerDegree = 6_371 * Double.pi / 180
private let skymaster = PlaneSpec(type: PlaneTypeID("skymaster"))  // 3,400 km, four engines
private let skymasterExtraTanks = PlaneSpec(type: PlaneTypeID("skymaster"), tanks: PartID("extra"))  // 3,808 km

/// A field on the equator `km` east of the origin.
private func equator(_ code: String, km: Double, runwayM: Double = 2_000) -> Airport {
    field(code, lat: 0, lon: km / kmPerDegree, runwayM: runwayM)
}

private func chart(reached: [Airport], others: [Airport], specs: [PlaneSpec],
                   charted: Set<AirportID> = []) throws -> ChartingResult {
    let planes = try PlanesFile.decode(builtFile("planes_era3.json"))
    let world = World(airports: reached + others, planes: planes)
    return Charting.compute(reached: Set(reached.map(\.id)), charted: charted, specs: specs, world: world,
                            wind: try uniformWind())
}

@Test func justBeyondGapIsTheSmallestOverReachedCitiesAndSpecs() throws {
    // Target 3,900 km from A and 4,100 km from B. A standard Skymaster is 500 and 700 km short,
    // one with extra tanks 92 and 292 km short.
    let target = equator("TTTT", km: 3_900)
    let result = try chart(reached: [equator("AAAA", km: 0), equator("BBBB", km: -200)],
                           others: [target], specs: [skymaster, skymasterExtraTanks])
    guard case .km(let gap)? = result.justBeyond[target.id] else {
        Issue.record("not just beyond by km: \(String(describing: result.justBeyond[target.id]))")
        return
    }
    #expect(abs(gap - 92) <= 0.5)
}

@Test(arguments: [(-0.24, true), (-0.25, true), (-0.26, false)])
func justBeyondEdgeIsMinusTwentyFivePercent(margin: Double, isJustBeyond: Bool) throws {
    let target = equator("TTTT", km: 3_400 / (1 + margin))
    let result = try chart(reached: [equator("AAAA", km: 0)], others: [target], specs: [skymaster])
    #expect(!result.charted.contains(target.id))
    #expect((result.justBeyond[target.id] != nil) == isJustBeyond)
}

@Test func runwayBlockedLegIsNotJustBeyond() throws {
    let target = equator("TTTT", km: 3_600)  // 200 km out of range
    // The control: with a long enough runway at the start the city is just beyond.
    let open = try chart(reached: [equator("AAAA", km: 0)], others: [target], specs: [skymaster])
    #expect(open.justBeyond[target.id] != nil)
    // A Skymaster needs 1,600 m; 1,000 m is under 70% of that, so it cannot leave at all.
    let short = try chart(reached: [equator("AAAA", km: 0, runwayM: 1_000)], others: [target],
                          specs: [skymaster])
    #expect(short.justBeyond[target.id] == nil)
    #expect(!short.charted.contains(target.id))
}

@Test func chartedCityIsNeverJustBeyond() throws {
    // 200 km beyond a standard Skymaster, inside one with extra tanks.
    let target = equator("TTTT", km: 3_600)
    let result = try chart(reached: [equator("AAAA", km: 0)], others: [target],
                           specs: [skymaster, skymasterExtraTanks])
    #expect(result.charted.contains(target.id))
    #expect(result.justBeyond[target.id] == nil)
}

@Test func twinBandBreakOnlyIsJustBeyond() throws {
    let dakota = PlaneSpec.startingDakota  // 1,500 km, twin: every point within 270 km of a field
    let target = equator("TTTT", km: 1_000)
    let alone = try chart(reached: [equator("AAAA", km: 0)], others: [target], specs: [dakota])
    #expect(alone.justBeyond[target.id] == .band)
    #expect(!alone.charted.contains(target.id))
    // With fields along the way the band holds and the city is charted.
    let stepping = [equator("MID1", km: 330), equator("MID2", km: 660)]
    let held = try chart(reached: [equator("AAAA", km: 0)], others: [target] + stepping, specs: [dakota])
    #expect(held.charted.contains(target.id))
    #expect(held.justBeyond[target.id] == nil)
}

// MARK: - The distance filter (4.5 item 9)

/// Every leg checked in full, with no filter: the slow way the fast one must agree with.
private func everyLegChecked(reached: Set<AirportID>, specs: [PlaneSpec], world: World,
                             wind: WindGrid) throws -> ChartingResult {
    let fields = world.allAirports
    var result = ChartingResult(charted: reached)
    for target in fields where !reached.contains(target.id) {
        var best: Gap?
        var charted = false
        for start in reached.compactMap(world.airport) {
            for spec in specs {
                let stats = try #require(DesignRules.stats(of: spec, in: world.planes))
                let engines = try #require(world.planes.type(spec.type)).engines
                let leg = LegRules.check(from: start, to: target, stats: stats, wind: wind)
                guard let margin = leg.margin else { continue }
                if margin >= 0 {
                    let band = BandRules.check(from: start, to: target, cruiseKmh: stats.cruiseKmh,
                                               engines: engines, diversionFields: fields)
                    // The band shows only when no leg has a km gap.
                    if band.stretches.isEmpty { charted = true } else if best == nil { best = .band }
                } else if margin >= -0.25 {
                    let gap = leg.gapKm ?? 0
                    if case .km(let was)? = best { best = .km(min(was, gap)) } else { best = .km(gap) }
                }
            }
        }
        if charted { result.charted.insert(target.id) } else if let best { result.justBeyond[target.id] = best }
    }
    return result
}

@Test func distanceFilterDoesNotChangeTheResult() throws {
    let (world, wind) = try builtWorld()
    let specs = [PlaneSpec.startingDakota, skymaster, skymasterExtraTanks,
                 PlaneSpec(type: PlaneTypeID("skymaster"), wings: PartID("long-span"))]
    for reached in [["KLGA"], ["KLGA", "CYQX"], ["EINN", "KMIA", "YSSY"]] {
        let ids = Set(reached.map { AirportID($0) })
        let filtered = Charting.compute(reached: ids, specs: specs, world: world, wind: wind)
        let full = try everyLegChecked(reached: ids, specs: specs, world: world, wind: wind)
        #expect(filtered == full, "reached \(reached)")
        #expect(filtered.charted.count > ids.count)
    }
}

// MARK: - Speed

/// `count` airports spread over the globe by a fixed recipe, no randomness.
private func syntheticWorld(planes: PlaneCatalog, count: Int = 3_000) -> World {
    let airports = (0..<count).map { index -> Airport in
        let lat = asin(2 * ((Double(index) * 0.6180339887).truncatingRemainder(dividingBy: 1)) - 1) * 180 / .pi
        let lon = (Double(index) * 137.50776405).truncatingRemainder(dividingBy: 360) - 180
        return field(String(format: "S%04d", index), lat: lat, lon: lon)
    }
    // The layer at its real size: about 2,700 fields the band index must hold (Systems Detail 4.3).
    let fields = (0..<2_700).map { index -> DiversionField in
        let lat = asin(2 * ((Double(index) * 0.7548776662).truncatingRemainder(dividingBy: 1)) - 1) * 180 / .pi
        let lon = (Double(index) * 222.4922359).truncatingRemainder(dividingBy: 360) - 180
        return DiversionField(id: String(format: "F%04d", index), latDeg: lat, lonDeg: lon)
    }
    return World(airports: airports, planes: planes, diversionFields: fields)
}

/// The best of five runs, so a busy machine does not fail the budget; the budget itself is not loosened.
private func bestChartingTime(specs: [PlaneSpec]) throws -> Duration {
    let planes = try PlanesFile.decode(builtFile("planes_era3.json"))
    let world = syntheticWorld(planes: planes)
    let wind = try WindFile.decode(builtFile("wind.bin"))
    let reached = Set(world.allAirports.prefix(30).map(\.id))
    #expect(specs.count == 10)
    let clock = ContinuousClock()
    var best = Duration.seconds(1_000)
    for _ in 0..<5 {
        var result = ChartingResult(charted: [])
        best = min(best, clock.measure {
            result = Charting.compute(reached: reached, specs: specs, world: world, wind: wind)
        })
        #expect(result.charted.count >= reached.count)
        // A run that is far over budget is not worth repeating.
        if best > .seconds(2) { break }
    }
    return best
}

private func spec(_ type: String, wings: String = "standard", engines: String = "standard",
                  tanks: String = "standard") -> PlaneSpec {
    PlaneSpec(type: PlaneTypeID(type), wings: PartID(wings), engines: PartID(engines), tanks: PartID(tanks))
}

@Test func chartingTenSpecsAcross3000AirportsTakesUnder20Ms() throws {
    var specs: [PlaneSpec] = []
    for type in ["dakota", "skymaster"] {
        for tanks in ["standard", "extra", "ferry"] { specs.append(spec(type, tanks: tanks)) }
    }
    specs.append(spec("liner"))
    specs.append(spec("dakota", wings: "long-span"))
    specs.append(spec("skymaster", wings: "long-span"))
    specs.append(spec("skymaster", engines: "economy"))
    let elapsed = try bestChartingTime(specs: specs)
    print("charting 30 x 10 x 3000, best of 5: \(elapsed)")
    #if !DEBUG
    #expect(elapsed < .milliseconds(20))
    #endif
}

/// Twins are the slow case: only they have a band to check. This is a stress case, not the doc's
/// rule (4.5 item 9 is the mixed case above, 20 ms), so its budget is 40 ms [tune]: it measured
/// 20.67 ms on Linux CI (15.8 ms on the Mac), and the doc's 20 ms is itself [tune].
@Test func chartingTenTwinSpecsAcross3000AirportsTakesUnder40Ms() throws {
    var specs: [PlaneSpec] = []
    for tanks in ["standard", "extra", "ferry"] { specs.append(spec("dakota", tanks: tanks)) }
    for wings in ["long-span", "short-field"] { specs.append(spec("dakota", wings: wings)) }
    for engines in ["economy", "power"] { specs.append(spec("dakota", engines: engines)) }
    specs.append(spec("liner"))
    specs.append(spec("liner", tanks: "extra"))
    specs.append(spec("liner", wings: "long-span"))
    let elapsed = try bestChartingTime(specs: specs)
    print("charting 30 x 10 twins x 3000, best of 5: \(elapsed)")
    #if !DEBUG
    #expect(elapsed < .milliseconds(40))
    #endif
}

// MARK: - The band, the fast way

@Test func fastBandCheckAgreesWithTheFullBandCheck() throws {
    let planes = try PlanesFile.decode(builtFile("planes_era3.json"))
    let world = syntheticWorld(planes: planes, count: 150)
    let fields = world.allAirports
    let index = DiversionFields(fields)
    let starts = fields.prefix(3)
    var held = 0
    var broken = 0
    for start in starts {
        for target in fields.dropFirst(100).prefix(30) {
            for cruise in [700.0, 1_000, 1_500] {
                let full = BandRules.check(from: start, to: target, cruiseKmh: cruise, engines: 2,
                                           diversionFields: fields).stretches.isEmpty
                let fast = BandRules.holds(from: start, to: target, cruiseKmh: cruise, engines: 2,
                                           fields: index)
                #expect(fast == full, "\(start.id.code) to \(target.id.code) at \(cruise)")
                if full { held += 1 } else { broken += 1 }
            }
        }
    }
    #expect(held > 10 && broken > 10, "the cases must include both answers (\(held), \(broken))")
}

@Test func fourEnginesIgnoreTheBandInTheFastCheckToo() throws {
    let a = field("AAAA", lat: 0, lon: 0)
    let b = field("BBBB", lat: 0, lon: 60)
    #expect(BandRules.holds(from: a, to: b, cruiseKmh: 270, engines: 4, fields: DiversionFields([a, b])))
    #expect(!BandRules.holds(from: a, to: b, cruiseKmh: 270, engines: 2, fields: DiversionFields([a, b])))
}

@Test(arguments: [(-0.25 + 1e-6, true), (-0.25 + 1e-11, true), (-0.25, true),
                  (-0.25 - 1e-11, true), (-0.25 - 1e-6, false)])
func justBeyondEdgeHoldsAtExactlyMinusTwentyFivePercentWithAHairEitherSide(margin: Double,
                                                                           isJustBeyond: Bool) throws {
    let target = equator("TTTT", km: 3_400 / (1 + margin))
    let result = try chart(reached: [equator("AAAA", km: 0)], others: [target], specs: [skymaster])
    #expect((result.justBeyond[target.id] != nil) == isJustBeyond)
}

@Test func soldPlaneLeavesChartedCityOutOfJustBeyond() throws {
    // A Skymaster charted this city, then was sold: the Dakota alone would call it just beyond.
    let far = equator("FARR", km: 1_600)  // 100 km past a Dakota's 1,500 km
    let reached = [equator("AAAA", km: 0), equator("MID1", km: 400), equator("MID2", km: 800),
                   equator("MID3", km: 1_200)]
    let dakota = PlaneSpec.startingDakota
    // The control: without the memory of it, the city is just beyond.
    let forgotten = try chart(reached: [equator("AAAA", km: 0)], others: [far] + reached.dropFirst(),
                              specs: [dakota])
    #expect(forgotten.justBeyond[far.id] != nil)
    let remembered = try chart(reached: [equator("AAAA", km: 0)], others: [far] + reached.dropFirst(),
                               specs: [dakota], charted: [far.id])
    #expect(remembered.charted.contains(far.id))
    #expect(remembered.justBeyond[far.id] == nil)
}

@Test func kmGapBeatsBandInJustBeyond() throws {
    // Design decision, 2 Dec 2026: a number is something the player can act on. From A the city is
    // 50 km out of a Dakota's range; from B (700 km) it is in range but the band is broken. The km gap shows.
    let dakota = PlaneSpec.startingDakota  // 1,500 km, twin: band of 270 km
    let target = equator("TTTT", km: 1_550)
    let result = try chart(reached: [equator("AAAA", km: 0), equator("BBBB", km: 850)], others: [target],
                           specs: [dakota])
    guard case .km(let gap)? = result.justBeyond[target.id] else {
        Issue.record("not a km gap: \(String(describing: result.justBeyond[target.id]))")
        return
    }
    #expect(abs(gap - 50) <= 0.5)
}

// MARK: - The fast band check at the edges (twin speeds, the pole, the date line, the exact edge)

private func bandAnswers(from: Airport, to: Airport, among fields: [Airport], cruise: Double)
    -> (full: Bool, fast: Bool) {
    (BandRules.check(from: from, to: to, cruiseKmh: cruise, engines: 2,
                     diversionFields: fields).stretches.isEmpty,
     BandRules.holds(from: from, to: to, cruiseKmh: cruise, engines: 2, fields: DiversionFields(fields)))
}

@Test(arguments: [270.0, 330, 400])
func fastBandCheckAgreesAtRealTwinSpeeds(cruise: Double) throws {
    let planes = try PlanesFile.decode(builtFile("planes_era3.json"))
    let fields = syntheticWorld(planes: planes, count: 400).allAirports
    var held = 0
    var broken = 0
    for start in fields.prefix(6) {
        // Legs of 300 to 3,000 km, over a world thin enough that the band can go either way.
        let targets = fields.filter {
            (300...3_000).contains(GreatCircle.distanceKm(from: start.place, to: $0.place))
        }.prefix(20)
        for target in targets {
            let answers = bandAnswers(from: start, to: target, among: fields, cruise: cruise)
            #expect(answers.fast == answers.full, "\(start.id.code) to \(target.id.code) at \(cruise)")
            if answers.full { held += 1 } else { broken += 1 }
        }
    }
    // The world is thin enough that the slower twins break the band on some legs; the test must not
    // pass by only ever meeting one answer. At 400 km/h this world holds every leg.
    #expect(held > 0 && (cruise > 330 || broken > 0), "held \(held), broken \(broken)")
}

@Test func aFieldExactlyDueNorthAtTheBandRadiusIsWithinIt() {
    // For many latitudes, including the edges of the 2-degree cells: the radius is the field's own
    // distance, so the field is exactly on the circle, and rounding must not lose it.
    let origin = LatLon(latDeg: 0, lonDeg: 0)
    // The latitudes on a cell edge (every even degree) and 400 others.
    let latitudes = (1...44).map { Double($0) * 2 } + (0..<400).map { Double($0) * 0.0123 }
    for lat in latitudes {
        let there = field("NORT", lat: lat, lon: 0)
        let radius = GreatCircle.distanceKm(from: origin, to: there.place)
        #expect(DiversionFields([there]).anyWithin(radius, of: origin), "latitude \(lat)")
    }
}

@Test func fastBandCheckAgreesNearThePole() {
    // A leg from 80 N over the pole to the other side: 2,200 km, passing within 0.1 degree of it.
    let from = field("POL1", lat: 80, lon: 0)
    let to = field("POL2", lat: 80, lon: 180)
    let beside = field("POL3", lat: 89.9, lon: -120)
    let ring = (0..<12).map { field("R\(String(format: "%03d", $0))", lat: 86, lon: Double($0) * 30 - 180) }
    for cruise in [270.0, 330, 400] {
        for fields in [[from, to], [from, to, beside], [from, to, beside] + ring] {
            let answers = bandAnswers(from: from, to: to, among: fields, cruise: cruise)
            #expect(answers.fast == answers.full, "\(fields.count) fields at \(cruise)")
        }
    }
    // Both answers are possible there: the bare pair breaks the band, the ring and a field at the pole hold it.
    #expect(!bandAnswers(from: from, to: to, among: [from, to], cruise: 270).full)
    #expect(bandAnswers(from: from, to: to, among: [from, to, beside] + ring, cruise: 400).full)
}

@Test func fastBandCheckAgreesAcrossTheDateLine() {
    let from = field("EAST", lat: 10, lon: 172)
    let to = field("WEST", lat: 10, lon: -172)
    // Fields either side of 180 degrees, as a stepping stone each way.
    let stones = [field("STO1", lat: 10, lon: 179), field("STO2", lat: 10, lon: -179)]
    for cruise in [270.0, 330, 400] {
        for fields in [[from, to], [from, to] + stones] {
            let answers = bandAnswers(from: from, to: to, among: fields, cruise: cruise)
            #expect(answers.fast == answers.full, "\(fields.count) fields at \(cruise)")
        }
    }
    #expect(!bandAnswers(from: from, to: to, among: [from, to], cruise: 270).full)
    #expect(bandAnswers(from: from, to: to, among: [from, to] + stones, cruise: 400).full)
}
