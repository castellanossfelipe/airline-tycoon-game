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
        let cities = stops.compactMap { world.airport($0) }
        guard cities.count == stops.count, let start = cities.first, let end = cities.last,
              let spec = state.fleet[plane]?.spec, let type = world.planes.type(spec.type)
        else { return nil }
        let distanceKm: Double
        let chipVerdict: String
        var failure: Failure?
        var reason: String?
        var fix: String?
        var rows: [Row] = []
        switch Engine.preview(.createRoute(stops: stops, planes: [plane]), on: state, world: world,
                              maxStops: maxStops) {
        case let .route(route):
            guard !route.legs.isEmpty else { return nil }
            distanceKm = route.legs.reduce(0) { $0 + $1.out.distanceKm }
            func city(_ id: AirportID) -> String { world.airport(id)?.city ?? id.code }
            if stops.count == 2, let leg = route.legs.first {
                rows = [(leg.out, end), (leg.back, start)].map { direction, destination in
                    Row(columnTitle: "To \(destination.city)", spare: Self.spare(direction.spareKm),
                        time: CardFormat.time(direction.blockTime))
                }
            } else {
                // Each direction names both its ends: "To Gander" would appear twice.
                rows = route.legs.flatMap { [$0.out, $0.back] }.map { direction in
                    Row(columnTitle: "\(city(direction.from)) → \(city(direction.to))",
                        spare: Self.spare(direction.spareKm), time: CardFormat.time(direction.blockTime))
                }
            }
            let directions = route.legs.flatMap { [$0.out, $0.back] }
            switch route.reason {
            case nil:
                let smallest = directions.compactMap(\.spareKm).min()
                chipVerdict = "In reach · \(Self.spare(smallest)) spare"
            case let .runway(airport):
                failure = .runway
                reason = "The runway at \(city(airport)) is too short for your \(type.name)."
                chipVerdict = "Runway too short"
            case let .range(from, to, worstGapKm):
                failure = .range
                if stops.count == 2 {
                    // The larger gap of the two directions.
                    let gap = directions.compactMap { $0.spareKm.map { -$0 } }.max() ?? 0
                    reason = "It runs out of range \(Self.gap(gap)) km short."
                    chipVerdict = "\(Self.gap(gap)) km out of range"
                } else {
                    // Only the worst direction, as the preview has it.
                    reason = "\(city(from)) → \(city(to)) runs out of range \(Self.gap(worstGapKm)) km short."
                    chipVerdict = "\(Self.gap(worstGapKm)) km out of range"
                }
            case let .band(minutes):
                failure = .band
                // Rounded up, so that it never reads as nearer than it is.
                let fromLand = Self.minutesFromAirport(bandMinutes: minutes)
                reason = "\(fromLand) at its farthest."
                fix = Self.bandFix(world.planes, type: type)
                chipVerdict = fromLand
            }
        case .refused(.routeExists):
            // The preview has no legs for it.
            distanceKm = zip(cities, cities.dropFirst()).reduce(0) {
                $0 + GreatCircle.distanceKm(from: $1.0.place, to: $1.1.place)
            }
            failure = .alreadyFlying
            chipVerdict = "Already flying"
        case .refused, .notPreviewed, .design:
            return nil
        }
        title = cities.map(\.city).joined(separator: " → ")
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

    /// What the chip says when the pen refuses a stop past `maxStops`.
    public static func limitChip(maxStops: Int) -> String { "A line holds \(maxStops) stops" }

    /// Nil for an airport or a plane that is not there, or a plane that cannot be planned with.
    public init?(from: AirportID, to: AirportID, plane: PlaneID, in state: GameState, world: World) {
        self.init(stops: [from, to], plane: plane, in: state, world: world)
    }

    /// "2 h 5 min from an airport": the hour a leg may be from one and what it goes beyond it, rounded up.
    static func minutesFromAirport(bandMinutes: Double) -> String {
        let minutes = (Double(bandLimitMinutes) + bandMinutes - 1e-9).rounded(.up)
        return "\(CardFormat.time(FlightHours(minutes / 60))) from an airport"
    }

    /// Spare range to the nearest kilometre, as the reason words a gap.
    private static func spare(_ spareKm: Double?) -> String {
        guard let spareKm else { return "—" }
        return spareKm < 0 ? "−\(gap(-spareKm)) km" : "\(CardFormat.grouped(spareKm.rounded())) km"
    }

    /// A gap is rounded up, and never reads as nothing, so closing the gap shown always clears it.
    private static func gap(_ km: Double) -> String {
        CardFormat.grouped(max(1, (km - 1e-9).rounded(.up)))
    }

    private static func word(_ engines: Int) -> String {
        switch engines {
        case 2: "two"
        case 3: "three"
        case 4: "four"
        default: "\(engines)"
        }
    }

    /// The rule and the fix, once, in the player's own plane's words (Systems Detail 4.3). Types of four
    /// engines or more have no such limit.
    private static func bandFix(_ planes: PlaneCatalog, type: PlaneType) -> String {
        let offered = planes.types.contains {
            $0.engines >= 4 && DesignRules.isAvailable(PlaneSpec(type: $0.id), in: planes)
        }
        let count = word(type.engines)
        let rule = "\(count.prefix(1).uppercased() + count.dropFirst())-engine planes like your \(type.name) must stay within "
            + "\(bandLimitMinutes / 60) h of an airport. "
        return rule + (offered ? "A four-engine plane can fly this." : "A four-engine plane can fly this. None you can build yet.")
    }
}

extension PlanCard {
    /// What floats above the finger while a handle is dragged (Systems Detail 16.3 items 3 and 5): the
    /// city the finger holds, and the worst of the legs that touch it, both directions. Nil if the line
    /// or the plane cannot be previewed.
    public static func fingerChip(stops: [AirportID], at index: Int, plane: PlaneID, in state: GameState,
                                  world: World, maxStops: Int = 6) -> String? {
        guard stops.indices.contains(index), let city = world.airport(stops[index])?.city else { return nil }
        switch Engine.preview(.createRoute(stops: stops, planes: [plane]), on: state, world: world,
                              maxStops: maxStops) {
        case let .route(route):
            guard route.legs.count == stops.count - 1 else { return nil }
            // The legs either side of the city.
            let touching = [index - 1, index].filter { route.legs.indices.contains($0) }.map { route.legs[$0] }
            // Worded from these legs alone, never from the route's first failure, which may be elsewhere:
            // the range gap, then a runway the legs leave from, then the legs' own band.
            let directions = touching.flatMap { [$0.out, $0.back] }
            if directions.contains(where: { ($0.spareKm ?? 0) < 0 }) {
                let gap = directions.compactMap { $0.spareKm.map { -$0 } }.max() ?? 0
                return "\(city) · \(Self.gap(gap)) km out of range"
            }
            if directions.contains(where: { $0.takeoff == .unusable }) {
                return "\(city) · Runway too short"
            }
            if touching.contains(where: { !$0.bandStretches.isEmpty }) {
                let minutes = touching.map(\.bandMinutes).max() ?? 0
                return "\(city) · \(Self.minutesFromAirport(bandMinutes: minutes))"
            }
            let smallest = directions.compactMap(\.spareKm).min()
            return "\(city) · In reach · \(Self.spare(smallest)) spare"
        case .refused(.routeExists):
            return "\(city) · Already flying"
        case .refused, .notPreviewed, .design:
            return nil
        }
    }
}
