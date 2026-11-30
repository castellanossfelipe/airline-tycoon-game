import Foundation
import Testing
import JBGeo

@Test(arguments: [
    (0.001, 1), (24.9, 1), (25.0, 1), (25.1, 2), (50.0, 2), (3178.9, 128),
])
func sampleCountIsTheLegOver25KmRoundedUp(distanceKm: Double, count: Int) {
    #expect(GreatCircle.sampleCount(distanceKm: distanceKm) == count)
}
