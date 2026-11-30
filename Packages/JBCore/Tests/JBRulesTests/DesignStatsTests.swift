import Foundation
import Testing
import JBRules
import JBWorld

/// The built `planes_era3.json`, as the app bundles it.
private func builtPlanes() throws -> PlaneCatalog {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBRulesTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()
    return try PlanesFile.decode(Data(contentsOf: root.appendingPathComponent(
        "App/Resources/World/planes_era3.json")))
}

private func spec(_ type: String = "dakota", wings: String = "standard", engines: String = "standard",
                  tanks: String = "standard", cabin: String = "standard") -> PlaneSpec {
    PlaneSpec(type: PlaneTypeID(type), wings: PartID(wings), engines: PartID(engines),
              tanks: PartID(tanks), cabin: PartID(cabin))
}

/// The stats a design should have, written by hand from Systems Detail 3.1 and 3.2.
struct Expected: Sendable {
    var rangeKm = 1_500.0
    var cruiseKmh = 270.0
    var runwayNeedM = 1_000.0
    var seats = 21
    var priceDollars = 120_000.0
    var fuelCost = 1.0
}

private func check(_ spec: PlaneSpec, _ expected: Expected) throws {
    let stats = try #require(try DesignRules.stats(of: spec, in: builtPlanes()))
    #expect(abs(stats.rangeKm - expected.rangeKm) < 1e-9)
    #expect(abs(stats.cruiseKmh - expected.cruiseKmh) < 1e-9)
    #expect(abs(stats.runwayNeedM - expected.runwayNeedM) < 1e-9)
    #expect(stats.seats == expected.seats)
    #expect(stats.priceDollars == expected.priceDollars)
    #expect(abs(stats.fuelCost - expected.fuelCost) < 1e-9)
}

/// One option on the stock Dakota changes only what the table of 3.2 says.
@Test(arguments: [
    (spec(wings: "standard"), Expected()),
    (spec(wings: "long-span"), Expected(rangeKm: 1_620, runwayNeedM: 1_150, priceDollars: 126_000)),
    (spec(wings: "short-field"),
     Expected(rangeKm: 1_425, cruiseKmh: 256.5, runwayNeedM: 750, priceDollars: 126_000)),
    (spec(engines: "standard"), Expected()),
    (spec(engines: "power"),
     Expected(cruiseKmh: 291.6, runwayNeedM: 900, priceDollars: 132_000, fuelCost: 1.15)),
    (spec(engines: "economy"), Expected(rangeKm: 1_590, cruiseKmh: 256.5, fuelCost: 0.9)),
    (spec(tanks: "standard"), Expected()),
    (spec(tanks: "extra"), Expected(rangeKm: 1_680, seats: 18, priceDollars: 123_600)),
    (spec(tanks: "ferry"), Expected(rangeKm: 1_875, seats: 15, priceDollars: 126_000)),
    (spec(cabin: "standard"), Expected()),
    (spec(cabin: "sleeper"), Expected(seats: 12, priceDollars: 126_000)),
    (spec(cabin: "tourist"), Expected(seats: 25)),
    (spec(cabin: "freighter"), Expected(seats: 0)),
    (spec(cabin: "combi"), Expected(seats: 10)),
])
func eachPartOptionChangesExactlyTheStatsOfTheTable(spec: PlaneSpec, expected: Expected) throws {
    try check(spec, expected)
}

@Test func theStockDakota() throws {
    try check(.startingDakota, Expected(rangeKm: 1_500, cruiseKmh: 270, runwayNeedM: 1_000, seats: 21,
                                        priceDollars: 120_000))
    #expect(PlaneSpec.startingDakota == spec())
}

@Test func aDakotaWithLongSpanWingsAndExtraTanks() throws {
    // 1,500 x 1.08 x 1.12, and 120,000 x 1.05 x 1.03.
    try check(spec(wings: "long-span", tanks: "extra"),
              Expected(rangeKm: 1_814.4, runwayNeedM: 1_150, seats: 18, priceDollars: 129_780))
}

@Test func aSkymasterWithExtraTanks() throws {
    try check(spec("skymaster", tanks: "extra"),
              Expected(rangeKm: 3_808, cruiseKmh: 360, runwayNeedM: 1_600, seats: 39,
                       priceDollars: 927_000))
}

@Test func ferryTankSeatsRoundDown() throws {
    // 21 x 0.75 = 15.75.
    #expect(try DesignRules.stats(of: spec(tanks: "ferry"), in: builtPlanes())?.seats == 15)
}

@Test func multipliersStackByMultiplying() throws {
    // Range 1,500 x 1.08 x 1.06 x 1.25; adding the three would give 2,085.
    try check(spec(wings: "long-span", engines: "economy", tanks: "ferry"),
              Expected(rangeKm: 2_146.5, cruiseKmh: 256.5, runwayNeedM: 1_150, seats: 15,
                       priceDollars: 132_300, fuelCost: 0.9))
    // Cruise 270 x 0.95 x 1.08, runway 1,000 x 0.75 x 0.90, price x 1.05 x 1.10 x 1.05,
    // seats 21 x 0.90 x 1.2.
    try check(spec(wings: "short-field", engines: "power", tanks: "extra", cabin: "tourist"),
              Expected(rangeKm: 1_596, cruiseKmh: 277.02, runwayNeedM: 675, seats: 22,
                       priceDollars: 142_758, fuelCost: 1.15))
}

@Test(arguments: [
    spec("concorde"), spec(wings: "swept"), spec(engines: "jet"), spec(tanks: "none"), spec(cabin: "bar"),
])
func aDesignWithSomethingTheCatalogDoesNotHaveHasNoStats(spec: PlaneSpec) throws {
    #expect(try DesignRules.stats(of: spec, in: builtPlanes()) == nil)
}

/// The price is in whole dollars, and every number comes from the catalog it is given.
@Test func thePriceIsRoundedToWholeDollars() throws {
    let part = #"{"id":"standard","name":"S","range":2,"cruise":1,"runway":1,"seats":1,"price":1,"fuelCost":1,"fares":1,"key":{"start":true},"available":true}"#
    let dear = part.replacingOccurrences(of: #""price":1,"#, with: #""price":1.005,"#)
    let json = #"{"types":[{"id":"a","name":"A","engines":2,"seats":10,"rangeKm":100,"cruiseKmh":200,"runwayNeedM":300,"pressurized":false,"arrives":"1946","priceDollars":101,"runningCostPerFhDollars":5,"available":true}],"parts":{"wings":[\#(dear)],"engines":[\#(part)],"tanks":[\#(part)],"cabin":[\#(part)]}}"#
    let stats = try #require(try DesignRules.stats(of: spec("a"), in: PlanesFile.decode(Data(json.utf8))))
    // 101 x 1.005 = 101.505, and the range takes wings, engines and tanks but never the cabin.
    #expect(stats.priceDollars == 102)
    #expect(stats.rangeKm == 800)
}
