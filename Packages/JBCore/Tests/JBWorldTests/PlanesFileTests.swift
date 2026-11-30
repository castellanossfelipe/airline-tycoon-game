import Foundation
import Testing
import JBWorld

private let standard = #"{"id":"standard","name":"Standard","range":1,"cruise":1,"runway":1,"seats":1,"price":1,"fuelCost":1,"fares":1,"key":{"start":true},"available":true}"#

private let plane = #"{"id":"a","name":"A","engines":2,"seats":10,"rangeKm":100,"cruiseKmh":200,"runwayNeedM":300,"pressurized":false,"arrives":"1946","priceDollars":1000,"runningCostPerFhDollars":5,"available":true}"#

private func file(types: String = plane, wings: String = standard, engines: String = standard,
                  tanks: String = standard, cabin: String = standard) -> String {
    #"{"types":[\#(types)],"parts":{"wings":[\#(wings)],"engines":[\#(engines)],"tanks":[\#(tanks)],"cabin":[\#(cabin)]}}"#
}

@Test func decodesTypesAndParts() throws {
    let catalog = try PlanesFile.decode(Data(file().utf8))
    #expect(catalog.type(PlaneTypeID("a")) == PlaneType(
        id: PlaneTypeID("a"), name: "A", engines: 2, seats: 10, rangeKm: 100, cruiseKmh: 200,
        runwayNeedM: 300, pressurized: false, arrives: "1946", priceDollars: 1000,
        runningCostPerFhDollars: 5, available: true))
    let option = try #require(catalog.option(PartID("standard"), in: .wings))
    #expect(option.name == "Standard")
    #expect(option.range == 1 && option.price == 1 && option.fuelCost == 1)
    #expect(option.key == PartKey(start: true))
    #expect(catalog.type(PlaneTypeID("b")) == nil)
    #expect(catalog.option(PartID("power"), in: .engines) == nil)
}

@Test func theBuiltPlanesFileHasSixTypesAndFourteenOptions() throws {
    let catalog = try PlanesFile.decode(builtWorldFile("planes_era3.json"))
    #expect(catalog.types.count == 6)
    #expect(PartSlot.allCases.map { catalog.options(in: $0).count } == [3, 3, 3, 5])
}

@Test(arguments: [
    // Not a planes file, cut short, a field and a slot missing, and a number as text.
    "", "not json", "[]", "{}", String(file().dropLast(20)),
    file(types: plane.replacingOccurrences(of: #""seats":10,"#, with: "")),
    file().replacingOccurrences(of: #""tanks""#, with: #""fins""#),
    file(types: plane.replacingOccurrences(of: #""rangeKm":100"#, with: #""rangeKm":"far""#)),
])
func aPlanesFileThatDoesNotDecodeIsRejected(text: String) {
    #expect {
        try PlanesFile.decode(Data(text.utf8))
    } throws: { error in
        if case PlanesFileError.unreadable = error { true } else { false }
    }
}

@Test(arguments: [
    (file(types: plane + "," + plane), PlanesFileError.listedTwice("a")),
    (file(wings: standard + "," + standard), .listedTwice("standard")),
    (file(engines: standard.replacingOccurrences(of: #""id":"standard""#, with: #""id":"other""#)),
     .noStandardOption(.engines)),
    (file(types: ""), .noTypes),
    (file(types: plane.replacingOccurrences(of: #""cruiseKmh":200"#, with: #""cruiseKmh":0"#)),
     .badNumber("a")),
    (file(types: plane.replacingOccurrences(of: #""priceDollars":1000"#, with: #""priceDollars":-1"#)),
     .badNumber("a")),
    (file(tanks: standard.replacingOccurrences(of: #""range":1"#, with: #""range":0"#)),
     .badNumber("standard")),
    (file(cabin: standard.replacingOccurrences(of: #""seats":1"#, with: #""seats":-0.5"#)),
     .badNumber("standard")),
])
func aPlanesFileThatMakesNoSenseIsRejected(text: String, expected: PlanesFileError) {
    #expect(throws: expected) { try PlanesFile.decode(Data(text.utf8)) }
}

@Test func aWorldCarriesItsPlanes() throws {
    let catalog = try PlanesFile.decode(Data(file().utf8))
    #expect(World(airports: [], planes: catalog).planes == catalog)
    #expect(World(airports: []).planes.types.isEmpty)
}
