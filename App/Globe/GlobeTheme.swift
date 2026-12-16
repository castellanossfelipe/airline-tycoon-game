import JBGeo
import SwiftUI

extension Color {
    init(_ rgb: RGB, opacity: Double = 1) {
        self.init(red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: opacity)
    }
}

/// Colors and line widths of the globe. The Era 3 starting palette is Design Language 4.2's (values in JBGeo
/// `Palette`); the real `EraTheme` is S6.1. The grey box stays for the stress scene, so that G0's numbers compare.
struct GlobeTheme: Equatable {
    var name: String
    var background: Color
    var disc: Color
    var coast: Color
    /// The range ring and the pen's rings.
    var ring: Color
    /// Your committed routes.
    var arc: Color
    /// The 60-minute rule's red stretch and its caption; never a city you can reach.
    var band: Color
    var label: Color
    var plane: Color
    /// A dot's ink, its quiet ink, and the lit core and halo of a city in reach (Design Language 3.1).
    var dotInk: Color
    var dotQuiet: Color
    var lightCore: Color
    var lightHalo: Color
    /// The dim light of a city a design on the workbench would chart (Systems Detail 4.5 item 7).
    var previewLight: Color
    /// The thin halo under every name (16.2 item 2).
    var nameHalo: Color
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
        band: .red,
        label: .black,
        plane: .black,
        dotInk: Color(white: 0.25),
        dotQuiet: Color(white: 0.25).opacity(0.5),
        lightCore: .white,
        lightHalo: Color(white: 0.6),
        previewLight: Color.blue.opacity(0.3),
        nameHalo: Color(Palette.paper, opacity: NameHalo.opacity))

    /// Design Language 4.2's Era 3 starting palette, as it stands [tune].
    static let era3 = GlobeTheme(
        name: "Era 3",
        background: Color(Palette.paper),
        disc: Color(Palette.sea),
        coast: Color(Palette.ink),
        ring: Color(Palette.routeInk),
        arc: Color(Palette.routeInk),
        band: Color(Palette.coral),
        label: Color(Palette.ink),
        plane: Color(Palette.ink),
        dotInk: Color(Palette.ink),
        dotQuiet: Color(Palette.ink, opacity: 0.5),
        lightCore: Color(Palette.lightCore),
        lightHalo: Color(Palette.lightHalo),
        previewLight: Color(Palette.lightHalo, opacity: 0.6),
        nameHalo: Color(NameHalo.colour, opacity: NameHalo.opacity))
}
