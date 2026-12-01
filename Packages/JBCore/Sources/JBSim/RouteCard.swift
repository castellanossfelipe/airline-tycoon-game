import JBRules
import JBWorld

/// The words of the route card (Design Language 5.1), from `Engine.preview`.
public struct RouteCard: Equatable, Sendable {
    public var title: String
    /// One for each direction; none for a route refused outright.
    public var lines: [String]
    /// That it works, or the one reason it does not.
    public var consequence: String
    public var canOpen: Bool
    public var canChangePlane: Bool
    /// The plane to portray.
    public var spec: PlaneSpec
    public var engines: Int

    /// Nil for an airport or a plane that is not there.
    public init?(from: AirportID, to: AirportID, plane: PlaneID, in state: GameState, world: World) {
        guard let start = world.airport(from), let end = world.airport(to),
              let spec = state.fleet[plane]?.spec, let type = world.planes.type(spec.type)
        else { return nil }
        title = "\(start.city) → \(end.city)"
        canChangePlane = state.idlePlanes.count > 1
        self.spec = spec
        engines = type.engines
        switch Engine.preview(.createRoute(stops: [from, to], planes: [plane]), on: state, world: world) {
        case let .route(route):
            lines = route.legs.flatMap { [Self.line($0.out), Self.line($0.back)] }
            consequence = Self.consequence(route.reason, world: world)
            canOpen = route.works
        case let .refused(error):
            lines = []
            consequence = error == .routeExists ? "You already fly this route" : "That can't be done"
            canOpen = false
        case .notPreviewed:
            return nil
        }
    }

    /// Distance, spare range and trip time: "1,243 km · +8% · 2 h 21 min".
    private static func line(_ direction: DirectionPreview) -> String {
        let spare: String
        if let margin = direction.margin, let spareKm = direction.spareKm {
            // A margin is rounded down and a gap up, so neither reads better than it is. The hair
            // keeps a whole number from slipping to its neighbour.
            spare = margin >= 0 ? "+\(Int(min((margin * 100 + 1e-9).rounded(.down), 1e15)))%"
                : "−\(grouped((-spareKm - 1e-9).rounded(.up))) km"
        } else {
            spare = "runway too short"
        }
        return "\(grouped(direction.distanceKm.rounded())) km · \(spare) · \(time(direction.blockTime))"
    }

    private static func consequence(_ reason: RouteProblem?, world: World) -> String {
        func city(_ id: AirportID) -> String { world.airport(id)?.city ?? id.code }
        switch reason {
        case nil:
            return "Works both ways"
        case let .runway(airport):
            return "Runway too short at \(city(airport))"
        case let .range(from, to, gapKm):
            return "Out of range from \(city(from)) to \(city(to)) by \(grouped((gapKm - 1e-9).rounded(.up))) km"
        case let .band(minutes):
            return "Outside the 60-minute band by \(grouped((minutes - 1e-9).rounded(.up))) min"
        }
    }

    /// A flight hour read as an hour, to the nearest minute.
    private static func time(_ blockTime: FlightHours?) -> String {
        guard let blockTime, blockTime.value.isFinite, blockTime.value < 1e6 else { return "—" }
        let minutes = Int((blockTime.value * 60).rounded())
        return minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h \(minutes % 60) min"
    }

    /// A whole number with commas between the thousands.
    private static func grouped(_ value: Double) -> String {
        var digits = String(Int(min(max(value, 0), 1e15)))
        var index = digits.count - 3
        while index > 0 {
            digits.insert(",", at: digits.index(digits.startIndex, offsetBy: index))
            index -= 3
        }
        return digits
    }
}
