import Testing
import JBGeo

private let centre = LatLon(latDeg: 48.94, lonDeg: -54.57)

@Test func windRingPointsStandAtTheirDistancesOnBearingsClockwiseFromNorth() {
    let distances = (0..<72).map { 1_000 + Double($0) * 10 }
    let points = RangeRing.points(around: centre, distancesKm: distances).map { LatLon($0) }
    // Closed on itself.
    #expect(points.count == 73)
    #expect(points.first == points.last)
    for (index, point) in points.dropLast().enumerated() {
        #expect(abs(GreatCircle.distanceKm(from: centre, to: point) - distances[index]) < 1e-6)
    }
    // The first point is due north and a quarter round is east of the centre.
    #expect(abs(points[0].lonDeg - centre.lonDeg) < 1e-6 && points[0].latDeg > centre.latDeg)
    #expect(points[18].lonDeg > centre.lonDeg)
}

@Test func aWindRingOfNothingIsTheCentreAndNoDistancesIsNoRing() {
    #expect(RangeRing.points(around: centre, distancesKm: []).isEmpty)
    let nothing = RangeRing.points(around: centre, distancesKm: Array(repeating: 0, count: 72))
    #expect(nothing.allSatisfy { GreatCircle.distanceKm(from: centre, to: LatLon($0)) < 1e-6 })
}
