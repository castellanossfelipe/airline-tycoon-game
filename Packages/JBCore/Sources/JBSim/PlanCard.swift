import JBGeo
import JBRules
import JBWorld

/// What the route card says: who flies, whether it can, why not, and what to do next. The rules
/// are `Engine.preview`'s; this only words them.
public struct PlanCard: Codable, Equatable, Sendable {
    public enum Verdict: String, Codable, Sendable {
        case works, fails
    }

    /// What stands in the way: the first problem, in the order the rules give them.
    public enum Failure: String, Codable, Sendable {
        case runway, range, band, alreadyFlying
    }

    /// The card's one pill.
    public enum Primary: String, Codable, Sendable {
        case openRoute, openWorkshop, none
    }

    /// One direction of the route.
    public struct Row: Codable, Equatable, Sendable {
        public var columnTitle: String
        /// Range left at the far end, with a true minus sign for a gap.
        public var spare: String
        public var time: String

        public init(columnTitle: String, spare: String, time: String) {
            self.columnTitle = columnTitle
            self.spare = spare
            self.time = time
        }
    }

    /// The hour a twin may be from a field. It mirrors the band in `BandRules.swift`, line 23
    /// (`bandKm`, an hour of flying); a Direction finder will widen it (Systems Detail 4.3).
    public static let bandLimitMinutes = 60

    public var title: String
    public var subtitle: String
    public var verdict: Verdict
    public var headline: String
    public var failure: Failure?
    /// Nil when it works, and for a route flown already, whose headline says it.
    public var reason: String?
    /// To and back; none for a route flown already.
    public var rows: [Row]
    public var fix: String?
    public var primary: Primary
    public var canChangePlane: Bool
    /// The verdict in a line, to float above the finger.
    public var chip: String
    /// The plane to portray.
    public var spec: PlaneSpec
    public var engines: Int

    /// The card for a line of two to `maxStops` stops. Nil if the line is refused, as for too many.
    public init?(stops: [AirportID], plane: PlaneID, in state: GameState, world: World, maxStops: Int = 6) {
        return nil
    }

    /// What the chip says when the pen refuses a stop past `maxStops`.
    public static func limitChip(maxStops: Int) -> String { "" }

    /// Nil for an airport or a plane that is not there, or a plane that cannot be planned with.
    public init?(from: AirportID, to: AirportID, plane: PlaneID, in state: GameState, world: World) {
        guard let start = world.airport(from), let end = world.airport(to),
              let spec = state.fleet[plane]?.spec, let type = world.planes.type(spec.type)
        else { return nil }
        let distanceKm: Double
        let chipVerdict: String
        var failure: Failure?
        var reason: String?
        var fix: String?
        var rows: [Row] = []
        switch Engine.preview(.createRoute(stops: [from, to], planes: [plane]), on: state, world: world) {
        case let .route(route):
            guard let leg = route.legs.first else { return nil }
            distanceKm = leg.out.distanceKm
            rows = [(leg.out, end), (leg.back, start)].map { direction, destination in
                Row(columnTitle: "To \(destination.city)", spare: Self.spare(direction.spareKm),
                    time: CardFormat.time(direction.blockTime))
            }
            switch route.reason {
            case nil:
                let smallest = [leg.out.spareKm, leg.back.spareKm].compactMap { $0 }.min()
                chipVerdict = "In reach · \(Self.spare(smallest)) spare"
            case let .runway(airport):
                failure = .runway
                let city = world.airport(airport)?.city ?? airport.code
                reason = "The runway at \(city) is too short for your \(type.name)."
                chipVerdict = "Runway too short"
            case .range:
                failure = .range
                // The larger gap of the two directions.
                let gap = [leg.out.spareKm, leg.back.spareKm].compactMap { $0.map { -$0 } }.max() ?? 0
                reason = "It runs out of range \(Self.gap(gap)) km short."
                chipVerdict = "\(Self.gap(gap)) km out of range"
            case let .band(minutes):
                failure = .band
                // Rounded up, so that it never reads as nearer than it is.
                let fromLand = Self.minutesFromLand(bandMinutes: minutes)
                reason = "Too far from land. At its farthest, this route is \(fromLand) from the nearest "
                    + "airport. A \(Self.word(type.engines))-engine plane may be at most "
                    + "\(Self.bandLimitMinutes / 60) h from one."
                fix = Self.bandFix(world.planes)
                chipVerdict = "Too far from land (\(fromLand))"
            }
        case .refused(.routeExists):
            // The preview has no legs for it.
            distanceKm = GreatCircle.distanceKm(from: start.place, to: end.place)
            failure = .alreadyFlying
            chipVerdict = "Already flying"
        case .refused, .notPreviewed:
            return nil
        }
        title = "\(start.city) → \(end.city)"
        subtitle = "\(CardFormat.grouped(distanceKm.rounded())) km · your \(type.name)"
        verdict = failure == nil ? .works : .fails
        headline = switch failure {
        case nil: "Your \(type.name) can fly this."
        case .alreadyFlying: "You already fly this route."
        case .runway, .range, .band: "Your \(type.name) can't fly this."
        }
        primary = switch failure {
        case nil: .openRoute
        case .alreadyFlying: Primary.none
        case .runway, .range, .band: .openWorkshop
        }
        self.failure = failure
        self.reason = reason
        self.rows = rows
        self.fix = fix
        canChangePlane = state.idlePlanes.count > 1
        chip = "\(end.city) · \(chipVerdict)"
        self.spec = spec
        engines = type.engines
    }

    /// "2 h 16 min": the band's hour and what the leg goes beyond it.
    static func minutesFromLand(bandMinutes: Double) -> String {
        let minutes = (Double(bandLimitMinutes) + bandMinutes - 1e-9).rounded(.up)
        return CardFormat.time(FlightHours(minutes / 60))
    }

    /// Spare range to the nearest kilometre, as the reason words a gap.
    private static func spare(_ spareKm: Double?) -> String {
        guard let spareKm else { return "—" }
        return spareKm < 0 ? "−\(gap(-spareKm)) km" : "\(CardFormat.grouped(spareKm.rounded())) km"
    }

    /// A gap never reads as nothing.
    private static func gap(_ km: Double) -> String {
        CardFormat.grouped(max(1, km.rounded()))
    }

    private static func word(_ engines: Int) -> String {
        switch engines {
        case 2: "two"
        case 3: "three"
        case 4: "four"
        default: "\(engines)"
        }
    }

    /// Types of four engines or more have no band.
    private static func bandFix(_ planes: PlaneCatalog) -> String {
        let offered = planes.types.contains {
            $0.engines >= 4 && DesignRules.isAvailable(PlaneSpec(type: $0.id), in: planes)
        }
        return offered ? "To fix: a four-engine plane has no such limit."
            : "To fix: a plane with more engines has no such limit. None you can build yet."
    }
}
