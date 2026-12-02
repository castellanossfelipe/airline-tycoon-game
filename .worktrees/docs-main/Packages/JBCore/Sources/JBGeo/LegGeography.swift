/// What a leg crosses, from its samples (Systems Detail 2.2).
public enum LegGeography {
    /// A leg has an ocean only if it flies more than this over it.
    static let oceanOverKm = 1_000.0

    /// 25 km for every sample on water.
    public static func overWaterKm(of samples: [LatLon], mask: LandMask) -> Double {
        Double(samples.count { !mask.isLand($0) }) * GreatCircle.sampleSpacingKm
    }

    /// The ocean with the most water samples, of equals the lower map value; nil unless its samples
    /// come to over 1,000 km.
    public static func ocean(of samples: [LatLon], mask: LandMask, oceans: OceanMap) -> Ocean? {
        var counts: [Ocean: Int] = [:]
        for sample in samples where !mask.isLand(sample) {
            if let ocean = oceans.ocean(at: sample) { counts[ocean, default: 0] += 1 }
        }
        // `allCases` is in map order and `max` keeps the first of equals, so a tie goes low.
        let most = Ocean.allCases.max { counts[$0, default: 0] < counts[$1, default: 0] }
        guard let most, Double(counts[most, default: 0]) * GreatCircle.sampleSpacingKm > oceanOverKm
        else { return nil }
        return most
    }
}
