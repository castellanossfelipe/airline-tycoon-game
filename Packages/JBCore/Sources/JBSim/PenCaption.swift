import JBGeo
import JBRules
import JBWorld

/// Words set on the pen line, and where.
public struct PenCaption: Codable, Equatable, Sendable {
    public var text: String
    public var lat: Double
    public var lon: Double

    /// "2 h 16 min from land", half way along the longest stretch the band breaks. The minutes are
    /// the leg's, as the rules give one figure for it. Nil for a leg in the band.
    public static func band(from: AirportID, to: AirportID, preview: RoutePreview, world: World) -> PenCaption? {
        guard let leg = preview.legs.first,
              let longest = leg.bandStretches.max(by: { $0.toKm - $0.fromKm < $1.toKm - $1.fromKm }),
              let start = world.airport(from)?.place, let end = world.airport(to)?.place,
              leg.out.distanceKm > 0
        else { return nil }
        let middle = GreatCircle.place(from: start, to: end,
                                       fraction: (longest.fromKm + longest.toKm) / 2 / leg.out.distanceKm)
        return PenCaption(text: "\(PlanCard.minutesFromLand(bandMinutes: leg.bandMinutes)) from land",
                          lat: middle.latDeg, lon: middle.lonDeg)
    }
}
