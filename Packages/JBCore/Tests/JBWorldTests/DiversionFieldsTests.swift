import Foundation
import Testing
import JBGeo
import JBWorld

@Test func diversionFieldsFileDecodes() throws {
    let fields = try DiversionFieldsFile.decode(builtWorldFile("diversion_fields.json"))
    #expect(fields.count > 1_000)
    let first = try #require(fields.first)
    #expect(first.place == LatLon(latDeg: first.latDeg, lonDeg: first.lonDeg))
}

@Test(arguments: ["id", "latDeg", "lonDeg"])
func diversionFieldsFileReportsAMissingField(field: String) throws {
    var second: [String: Any] = ["id": "BBBB", "latDeg": 1.5, "lonDeg": 2.5]
    second[field] = nil
    let data = try JSONSerialization.data(withJSONObject: [["id": "AAAA", "latDeg": 1.0, "lonDeg": 2.0], second])
    #expect(throws: AirportsFileError.missingField(field, entry: 1)) { try DiversionFieldsFile.decode(data) }
}

@Test func diversionFieldsAreNeverDrawnNamedOrPickable() throws {
    let fields = try DiversionFieldsFile.decode(builtWorldFile("diversion_fields.json"))
    let airports = try AirportsFile.decode(builtWorldFile("airports.json"))
    let world = World(airports: airports, diversionFields: fields)
    #expect(world.diversionFields.count == fields.count)
    #expect(world.allAirports.count == airports.count)
    for field in fields.prefix(200) {
        #expect(world.airport(AirportID(field.id)) == nil)
    }
    #expect(Set(fields.map(\.id)).isDisjoint(with: Set(airports.map(\.id.code))))
}

@Test func aWorldWithoutTheLayerHasNoDiversionFields() {
    #expect(World(airports: []).diversionFields.isEmpty)
}
