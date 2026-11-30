import Foundation
import Testing
import JBGeo

@Test(arguments: [
    (0.001, 1), (24.9, 1), (25.0, 1), (25.1, 2), (50.0, 2), (3178.9, 128),
])
func sampleCountIsTheLegOver25KmRoundedUp(distanceKm: Double, count: Int) {
    #expect(GreatCircle.sampleCount(distanceKm: distanceKm) == count)
}

private let newYork = LatLon(latDeg: 40.78, lonDeg: -73.87)
private let london = LatLon(latDeg: 51.47, lonDeg: -0.46)
private let nadi = LatLon(latDeg: -17.76, lonDeg: 177.44)
private let apia = LatLon(latDeg: -13.83, lonDeg: -172.01)

private func km(_ a: LatLon, _ b: LatLon) -> Double {
    angle(a.unitVector, b.unitVector) * Earth.radiusKm
}

/// Sample i sits at fraction (i + 0.5) / n: on the great circle, half a gap in from each end.
@Test(arguments: [(newYork, london), (nadi, apia)])
func samplesSitOnTheGreatCircleAtMost25KmApart(start: LatLon, end: LatLon) throws {
    let length = km(start, end)
    let samples = GreatCircle.samples(from: start, to: end)
    try #require(samples.count == GreatCircle.sampleCount(distanceKm: length))
    let gap = length / Double(samples.count)
    #expect(gap <= 25)
    for (index, sample) in samples.enumerated() {
        let along = (Double(index) + 0.5) * gap
        // Adding up to the whole length only on the path itself.
        #expect(abs(km(start, sample) - along) < 1e-6)
        #expect(abs(km(sample, end) - (length - along)) < 1e-6)
    }
}
