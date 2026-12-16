import SwiftUI

/// Colors and line widths of the globe. Throwaway palettes; the real `EraTheme` is S6.1.
struct GlobeTheme: Equatable {
    var name: String
    var background: Color
    var disc: Color
    var coast: Color
    var ring: Color
    var arc: Color
    var label: Color
    var plane: Color
    /// Reach tones as roles (Design Language 4.2): a dot's full ink, its accent, and its quiet.
    var dotFull: Color
    var dotAccent: Color
    var dotQuiet: Color
    /// The dim light of a city a design on the workbench would chart (Systems Detail 4.5 item 7).
    var previewLight: Color
    var coastWidth: CGFloat = 1
    var ringWidth: CGFloat = 1.5
    var arcWidth: CGFloat = 2
    /// The pen is the coast's colour, this faint.
    var penOpacity = 0.4
    /// The ring round the airport a line may be drawn from. [tune]
    var handleOpacity = 0.5

    static let greyBox = GlobeTheme(
        name: "Grey box",
        background: .white,
        disc: Color(white: 0.92),
        coast: Color(white: 0.25),
        ring: .blue,
        arc: .red,
        label: .black,
        plane: .black,
        dotFull: .red,
        dotAccent: .blue,
        dotQuiet: Color(white: 0.25).opacity(0.5),
        previewLight: Color.blue.opacity(0.3))

    static let paper = GlobeTheme(
        name: "Paper",
        background: Color(red: 0.96, green: 0.93, blue: 0.85),
        disc: Color(red: 0.91, green: 0.86, blue: 0.74),
        coast: Color(red: 0.36, green: 0.26, blue: 0.16),
        ring: Color(red: 0.10, green: 0.35, blue: 0.38),
        arc: Color(red: 0.62, green: 0.16, blue: 0.10),
        label: Color(red: 0.22, green: 0.15, blue: 0.09),
        plane: Color(red: 0.10, green: 0.08, blue: 0.06),
        dotFull: Color(red: 0.62, green: 0.16, blue: 0.10),
        dotAccent: Color(red: 0.10, green: 0.35, blue: 0.38),
        dotQuiet: Color(red: 0.36, green: 0.26, blue: 0.16).opacity(0.5),
        previewLight: Color(red: 0.10, green: 0.35, blue: 0.38).opacity(0.3))
}
