import Foundation

/// Where the snap name floats while a line is drawn (Systems Detail 16.3 item 3): above the thumb, because
/// the finger hides what it touches, and below it near the top edge.
public enum FingerChipPlacement {
    /// How far from the touch the chip floats. [tune]
    public static let gapPt = 64.0
    /// Room kept clear on each side of the chip.
    public static let sideMarginPt = 8.0
    /// The chip goes below when its middle would be within this of the top inset. [tune]
    public static let topClearancePt = 24.0

    /// The middle of the chip: `gapPt` above the finger, or below it if that would be within
    /// `topClearancePt` of `topInset`, and kept `sideMarginPt` inside the screen's width.
    public static func position(finger: ScreenPoint, chipWidth: Double, screenWidth: Double,
                                topInset: Double) -> ScreenPoint {
        let half = chipWidth / 2 + sideMarginPt
        let above = finger.y - gapPt
        return ScreenPoint(x: min(max(finger.x, half), max(half, screenWidth - half)),
                           y: above < topInset + topClearancePt ? finger.y + gapPt : above)
    }
}

/// A name placed for the first time fades in (Systems Detail 16.2 item 3).
public enum NameFade {
    /// [tune]
    public static let seconds = 0.12

    /// 0 when the name is new, 1 from `seconds` on, linear between. With Reduce Motion, always 1.
    public static func opacity(ageSeconds: Double, reduceMotion: Bool) -> Double {
        if reduceMotion { return 1 }
        return min(max(ageSeconds / seconds, 0), 1)
    }
}
