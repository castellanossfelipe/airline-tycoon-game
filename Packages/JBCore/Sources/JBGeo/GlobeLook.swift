import Foundation

/// A colour as 0xRRGGBB. Pure data: the shell turns it into a SwiftUI colour.
public struct RGB: Equatable, Hashable, Sendable {
    public let hex: UInt32

    public init(hex: UInt32) {
        self.hex = hex
    }

    public var red: Double { Double((hex >> 16) & 0xFF) / 255 }
    public var green: Double { Double((hex >> 8) & 0xFF) / 255 }
    public var blue: Double { Double(hex & 0xFF) / 255 }

    /// WCAG relative luminance.
    var luminance: Double {
        func linear(_ value: Double) -> Double {
            value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }
}

/// The Era 3 starting palette (Design Language 4.2) and the one light colour (3.4). [tune]: the style bible
/// (S6.1) makes them exact.
public enum Palette {
    public static let paper = RGB(hex: 0xE9DFC7)
    public static let sea = RGB(hex: 0xD5DDD2)
    public static let coastalSea = RGB(hex: 0xBFD0C9)
    public static let land = RGB(hex: 0xE4C56C)
    public static let ink = RGB(hex: 0x2E2B25)
    public static let routeInk = RGB(hex: 0x2B4D4B)
    public static let graticule = RGB(hex: 0x2F6F6B)
    public static let graticuleOpacity = 0.45
    /// Losing routes, warnings and the 60-minute rule's red stretch; never a city you can reach.
    public static let coral = RGB(hex: 0xC2533A)
    public static let coralDark = RGB(hex: 0x9E3B26)
    public static let night = RGB(hex: 0x141C33)
    public static let lightCore = RGB(hex: 0xFFF8E6)
    public static let light = RGB(hex: 0xFFD27A)
    public static let lightHalo = RGB(hex: 0xFFB340)

    /// WCAG contrast, 1 to 21.
    public static func contrastRatio(_ a: RGB, _ b: RGB) -> Double {
        let high = max(a.luminance, b.luminance)
        let low = min(a.luminance, b.luminance)
        return (high + 0.05) / (low + 0.05)
    }
}

/// How a dot is drawn (Design Language 3.1; Systems Detail 16.2 item 6): shape carries the meaning, light
/// adds emphasis. Solid is "you can go", a ring is "almost", a notched ring is the 60-minute rule, and light
/// is "for this plane, now". So "almost" never vanishes on yellow land.
public struct DotLook: Equatable, Sendable {
    public enum Colour: Equatable, Sendable {
        case ink, inkQuiet, lightCore

        public var rgb: RGB { self == .lightCore ? Palette.lightCore : Palette.ink }
    }

    /// The fill of a solid dot; nil for a ring.
    public var fill: Colour?
    /// The rim of a solid dot, or the line of a ring.
    public var stroke: Colour
    /// How much of the light halo shows behind the dot: 1 in reach, a half just beyond, none otherwise.
    public var haloStrength: Double

    public init(fill: Colour?, stroke: Colour, haloStrength: Double) {
        self.fill = fill
        self.stroke = stroke
        self.haloStrength = haloStrength
    }

    /// The palette colours the look uses.
    public var colours: [RGB] {
        (fill.map { [$0.rgb] } ?? []) + [stroke.rgb] + (haloStrength > 0 ? [Palette.lightHalo] : [])
    }

    public static func of(_ dot: DrawnDot) -> DotLook {
        switch dot.light {
        case .reach: return DotLook(fill: .lightCore, stroke: .ink, haloStrength: 1)
        case .beyond: return DotLook(fill: nil, stroke: .ink, haloStrength: 0.5)
        case .none: break
        }
        let ink: Colour = dot.tone == .quiet ? .inkQuiet : .ink
        return DotLook(fill: dot.shape == .solid ? ink : nil, stroke: ink, haloStrength: 0)
    }
}

/// The thin neutral halo under every name on the globe, so it reads over coastlines, routes and rings
/// whatever is under it (Systems Detail 16.2 item 2, decided 16 Dec 2026): one colour, not the one under.
public enum NameHalo {
    public static let widthPt = 1.5
    public static let colour = Palette.paper
    public static let opacity = 0.7
}
