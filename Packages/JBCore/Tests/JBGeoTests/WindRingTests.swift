import Testing
import JBGeo

private let centres = [
    LatLon(latDeg: 48.9369, lonDeg: -54.5681), LatLon(latDeg: -17.7554, lonDeg: 177.443),
    LatLon(latDeg: 0, lonDeg: 0), LatLon(latDeg: 90, lonDeg: 0),
]

private func ring(_ centre: LatLon, rangeKm: Double = 1_500, cruiseKmh: Double = 270,
                  _ wind: WindGrid) -> [Double] {
    RangeRing.windDistancesKm(around: centre, stillAirRangeKm: rangeKm, cruiseKmh: cruiseKmh, wind: wind)
}

@Test(arguments: centres)
func withNoWindTheRingIsACircleOfTheRange(centre: LatLon) throws {
    let distances = try ring(centre, uniformWind(eastKmh: 0, northKmh: 0))
    #expect(distances.count == 72)
    #expect(distances.allSatisfy { abs($0 - 1_500) < 1e-6 })
}

@Test(arguments: centres)
func onAUniformWindEachRingDistanceSolvesItsOwnEquation(centre: LatLon) throws {
    let wind = try uniformWind(eastKmh: 60, northKmh: -25)
    for (index, d) in ring(centre, wind).enumerated() {
        let tailwind = Tailwind.kmh(from: centre, bearingDeg: Double(index) * 5, distanceKm: d, wind: wind)
        #expect(abs(d - 1_500 * (270 + tailwind) / 270) < 0.5, "bearing \(index * 5)")
    }
}

/// From the equator, due west stays due west, so the whole wind is against the plane.
@Test(arguments: [270.0, 300])
func aHeadwindOfTheCruiseSpeedOrMoreLeavesNoRange(windKmh: Double) throws {
    let distances = try ring(LatLon(latDeg: 0, lonDeg: 0), uniformWind(eastKmh: windKmh, northKmh: 0))
    #expect(distances[54] == 0)
    // Due east the same wind carries it that much further.
    #expect(abs(distances[18] - 1_500 * (270 + windKmh) / 270) < 0.5)
    #expect(distances.allSatisfy { $0.isFinite && $0 >= 0 })
}

@Test(arguments: [
    (0.0, 270.0), (-5, 270), (1_500, 0), (1_500, -10), (.nan, 270), (1_500, .nan), (.infinity, 270),
    (1_500, .infinity),
])
func aRingWithNoRangeOrNoSpeedIsNothingAndNeverNaN(rangeKm: Double, cruiseKmh: Double) throws {
    let distances = try ring(LatLon(latDeg: 10, lonDeg: 20), rangeKm: rangeKm, cruiseKmh: cruiseKmh,
                             uniformWind(eastKmh: 40, northKmh: 10))
    #expect(distances == Array(repeating: 0, count: 72))
}
