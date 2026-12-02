import Foundation
import Testing
import JBGeo
import JBWorld

@Test func decodesTheBuiltAirportsIntoTypedAirports() throws {
    let airports = try AirportsFile.decode(builtWorldFile("airports.json"))
    #expect(airports.count == 61)
    let gander = try #require(airports.first { $0.id == AirportID("CYQX") })
    #expect(gander.city == "Gander")
    #expect(gander.name == "Gander")
    #expect(gander.tags == [.x])
    #expect(gander.place == LatLon(latDeg: gander.latDeg, lonDeg: gander.lonDeg))
    #expect(abs(gander.latDeg - 48.94) < 0.1)
    #expect(abs(gander.lonDeg - -54.57) < 0.1)
    #expect(gander.elevationFt == 496)
}

@Test func sydneyIsInTheBuiltAirports() throws {
    let airports = try AirportsFile.decode(builtWorldFile("airports.json"))
    let sydney = try #require(airports.first { $0.id == AirportID("YSSY") })
    #expect(sydney.city == "Sydney")
    #expect(abs(sydney.latDeg - -33.95) < 0.1)
    #expect(abs(sydney.lonDeg - 151.18) < 0.1)
}

private var complete: [String: Any] { [
    "id": "AAAA", "city": "Town", "name": "Field", "tags": ["H", "G"],
    "latDeg": 10.5, "lonDeg": -20.25, "elevationFt": -11,
    "baseRunwayM": 2000, "hot": false,
] }

@Test(arguments: ["id", "city", "name", "tags", "latDeg", "lonDeg", "elevationFt"])
func missingRequiredFieldIsNamedInTheError(field: String) throws {
    var second = complete
    second[field] = nil
    let data = try JSONSerialization.data(withJSONObject: [complete, second])
    let error = #expect(throws: AirportsFileError.self) { try AirportsFile.decode(data) }
    #expect(error == .missingField(field, entry: 1))
    #expect(error?.description == "airports.json: entry 1 has no \"\(field)\"")
}

@Test func airportIDIsStoredAsItsString() throws {
    let data = try JSONEncoder().encode([AirportID("CYQX")])
    #expect(String(decoding: data, as: UTF8.self) == "[\"CYQX\"]")
    #expect(try JSONDecoder().decode([AirportID].self, from: data) == [AirportID("CYQX")])
}

@Test(arguments: ["id", "city", "name", "tags", "latDeg", "lonDeg", "elevationFt"])
func nullRequiredFieldIsNamedInTheError(field: String) throws {
    var second = complete
    second[field] = NSNull()
    let data = try JSONSerialization.data(withJSONObject: [complete, second])
    #expect(throws: AirportsFileError.missingField(field, entry: 1)) { try AirportsFile.decode(data) }
}

@Test func everyBuiltAirportHasThePlaceholderRunwayAndIsNotHot() throws {
    let airports = try AirportsFile.decode(builtWorldFile("airports.json"))
    #expect(airports.count == 61)
    let others = airports.filter { $0.baseRunwayM != 2_000 || $0.hot }.map(\.id.code)
    #expect(others.isEmpty)
}

@Test(arguments: ["baseRunwayM", "hot"])
func anEntryWithoutItsRunwayDataIsRefusedAndTheFieldNamed(field: String) throws {
    var absent = complete
    absent[field] = nil
    var null = complete
    null[field] = NSNull()
    for second in [absent, null] {
        let data = try JSONSerialization.data(withJSONObject: [complete, second])
        #expect(throws: AirportsFileError.missingField(field, entry: 1)) { try AirportsFile.decode(data) }
    }
}
