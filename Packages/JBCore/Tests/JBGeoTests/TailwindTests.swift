import Testing
import JBGeo

/// The same wind everywhere.
func uniformWind(eastKmh: Double, northKmh: Double) throws -> WindGrid {
    try #require(WindGrid(columns: 1, rows: 1,
                          cells: [Wind(eastKmh: eastKmh, northKmh: northKmh)]))
}

/// A different wind in each 5° cell.
private func unevenWind() throws -> WindGrid {
    let cells: [Wind] = (0..<2_592).map { (index: Int) -> Wind in
        let row: Int = index / 72
        let column: Int = index % 72
        let east: Int = (column * 7 + row) % 90 - 30
        let north: Int = (row * 5 + column) % 40 - 20
        return Wind(eastKmh: Double(east), northKmh: Double(north))
    }
    return try #require(WindGrid(columns: 72, rows: 36, cells: cells))
}

private func place(_ latDeg: Double, _ lonDeg: Double) -> LatLon {
    LatLon(latDeg: latDeg, lonDeg: lonDeg)
}

@Test func aWesterlyHelpsDueEastAndHindersDueWestByItsSpeed() throws {
    let wind = try uniformWind(eastKmh: 50, northKmh: 0)
    let east = Tailwind.kmh(from: place(0, 0), to: place(0, 30), wind: wind)
    let west = Tailwind.kmh(from: place(0, 30), to: place(0, 0), wind: wind)
    #expect(abs(east - 50) < 1e-9)
    #expect(abs(west + 50) < 1e-9)
}

@Test func aNorthWindwardWindCountsOnlyAlongTheWayNorth() throws {
    let wind = try uniformWind(eastKmh: 0, northKmh: 40)
    let along = Tailwind.kmh(from: place(0, 0), to: place(0, 30), wind: wind)
    let north = Tailwind.kmh(from: place(0, 10), to: place(60, 10), wind: wind)
    #expect(abs(along) < 1e-9)
    #expect(abs(north - 40) < 1e-9)
}

@Test(arguments: [
    (place(48.9, -54.6), place(52.7, -8.9)), (place(21.3, -157.9), place(35.6, 139.8)),
    (place(59.9, 10.6), place(61.2, -150)), (place(-17.8, 177.4), place(-13.8, -172)),
    (place(1.4, 103.9), place(-33.9, 151.2)),
])
func theWayBackHasTheOppositeTailwind(from: LatLon, to: LatLon) throws {
    let wind = try unevenWind()
    let leg = LegTailwind(from: from, to: to, wind: wind)
    #expect(leg.outKmh == Tailwind.kmh(from: from, to: to, wind: wind))
    #expect(leg.backKmh == -leg.outKmh)
    // Flying it from the other end meets the same 20 points the other way round.
    #expect(abs(Tailwind.kmh(from: to, to: from, wind: wind) - leg.backKmh) < 1e-6)
}

@Test(arguments: [
    (place(40, -70), place(40, -70)), (place(90, 0), place(90, 120)), (place(10, 180), place(10, -180)),
])
func aZeroLengthLegHasNoTailwind(from: LatLon, to: LatLon) throws {
    let leg = try LegTailwind(from: from, to: to, wind: uniformWind(eastKmh: 80, northKmh: 30))
    #expect(leg.outKmh == 0)
    #expect(leg.backKmh == 0)
}

/// Over the pole the way turns from due north to due south, so a wind blowing north helps for half
/// the leg and hinders for the other half. On the start's heading it would help all the way.
@Test func theWindCountsOnTheHeadingAtEachPoint() throws {
    let wind = try uniformWind(eastKmh: 0, northKmh: 100)
    let overThePole = Tailwind.kmh(from: place(60, -90), to: place(60, 90), wind: wind)
    #expect(abs(overThePole) < 1e-6)
}

@Test func aLegGivenByBearingAndDistanceMeetsTheWindOfThatLeg() throws {
    let wind = try unevenWind()
    // Due east along the equator for 30° of it.
    let km = 30 * Double.pi / 180 * 6_371
    let byBearing = Tailwind.kmh(from: place(0, 0), bearingDeg: 90, distanceKm: km, wind: wind)
    let byEnds = Tailwind.kmh(from: place(0, 0), to: place(0, 30), wind: wind)
    #expect(abs(byBearing - byEnds) < 1e-9)
    #expect(Tailwind.kmh(from: place(0, 0), bearingDeg: 90, distanceKm: 0, wind: wind) == 0)
}
