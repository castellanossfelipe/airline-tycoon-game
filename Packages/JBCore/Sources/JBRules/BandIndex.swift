import Foundation
import JBGeo
import JBWorld

extension BandRules {
    /// Whether the leg keeps inside the band: the answer of `check(...)` having no stretch, found
    /// the fast way, stopping at the first sample out of the band.
    public static func holds(from: Airport, to: Airport, cruiseKmh: Double, engines: Int,
                             fields: DiversionFields) -> Bool {
        guard engines == 2, cruiseKmh > 0 else { return true }
        let sampler = LegSampler(from: from.place, to: to.place)
        // A leg that is no longer than two bands has every sample within a band of one end.
        if sampler.lengthKm / 2 < cruiseKmh - 1e-6 { return true }
        // Only the fields within a band of some point of the leg matter: those within half the
        // leg and a band of its middle. Found once, not once per sample.
        let middle = sampler.sample(sampler.count / 2)
        let nearby = fields.candidates(within: sampler.lengthKm / 2 + cruiseKmh, of: middle)
        let cosRadius = cos(cruiseKmh / Earth.radiusKm)
        let fromVector = from.place.unitVector
        let toVector = to.place.unitVector
        // Made one at a time from the middle outward: a leg breaks the band mostly in its middle,
        // and the first sample out ends the check.
        let count = sampler.count
        for step in 0..<(2 * count) {
            let index = count / 2 + (step.isMultiple(of: 2) ? step / 2 : -(step + 1) / 2)
            guard (0..<count).contains(index) else { continue }
            let here = sampler.vector(index)
            let sample = { sampler.sample(index) }
            let covered = DiversionFields.within(cruiseKmh, cosRadius: cosRadius, here: here, there: fromVector,
                                                 place: sample(), fieldPlace: from.place)
                || DiversionFields.within(cruiseKmh, cosRadius: cosRadius, here: here, there: toVector,
                                          place: sample(), fieldPlace: to.place)
                || fields.anyWithin(cruiseKmh, of: sample(), at: here, among: nearby, cosRadius: cosRadius)
            if !covered { return false }
        }
        return true
    }
}
