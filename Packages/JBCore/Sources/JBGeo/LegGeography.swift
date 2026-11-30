/// What a leg crosses, from its samples (Systems Detail 2.2).
public enum LegGeography {
    /// 25 km for every sample on water.
    public static func overWaterKm(of samples: [LatLon], mask: LandMask) -> Double {
        Double(samples.count { !mask.isLand($0) }) * GreatCircle.sampleSpacingKm
    }
}
