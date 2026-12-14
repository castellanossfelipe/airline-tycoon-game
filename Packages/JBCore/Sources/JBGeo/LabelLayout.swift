import Foundation

/// What a name belongs to, in the order names are tried (Systems Detail 16.2 item 2).
public enum LabelKind: Int, Codable, Equatable, Sendable, CaseIterable {
    case selected, snapTarget, justBeyond, yours, historyMarker, gateway, crossroads, rest, town
}

public enum LabelSpot: Codable, Equatable, Sendable, CaseIterable {
    case right, left, above, below
}

public struct LabelCandidate: Equatable, Sendable {
    public var id: String
    public var kind: LabelKind
    public var sortKey: Double
    public var point: ScreenPoint
    public var depth: Double
    public var width: Double
    public var height: Double
    public var dotRadius: Double

    public init(id: String, kind: LabelKind, sortKey: Double, point: ScreenPoint, depth: Double, width: Double,
                height: Double, dotRadius: Double) {
        self.id = id
        self.kind = kind
        self.sortKey = sortKey
        self.point = point
        self.depth = depth
        self.width = width
        self.height = height
        self.dotRadius = dotRadius
    }
}

public struct PlacedLabel: Equatable, Sendable {
    public var id: String
    public var spot: LabelSpot
    public var rect: ScreenRect

    public init(id: String, spot: LabelSpot, rect: ScreenRect) {
        self.id = id
        self.spot = spot
        self.rect = rect
    }
}

/// Which names go where on the globe (Systems Detail 16.2 items 2, 3 and 5). Pure: the shell projects the
/// airports, measures each name once per theme and passes everything in.
public enum LabelLayout {
    /// Space between two shapes (names, dots, the card, the screen edge). [tune]
    public static let paddingPt = 4.0
    /// Space between a dot's edge and its own name. [tune]
    public static let spotGapPt = 3.0
    public static let maxNames = 12
    /// Above this camera speed at the screen middle, names are only removed, never added. [tune]
    public static let stillSpeedPtPerSec = 20.0
    /// Regional towns are named only from this zoom. [tune]
    public static let townZoom = 4.0
    /// Points within 15 degrees of the rim get no name [tune]: 75 degrees or more from the view's centre.
    /// A candidate carries `depth`, the cosine of that angle, so no `acos` is needed. Exactly at the cut,
    /// no name.
    public static let rimDepth = cos(75 * Double.pi / 180)

    /// The names to draw, in rank order, so the shell does not sort again.
    ///
    /// Rank is the kind (selected, snap target, just beyond, yours, history marker, gateway, crossroads,
    /// rest, town), then `sortKey` (bigger first), then ID. A name tries four spots, right, left, above,
    /// below, and is placed if it is 4 pt clear of every placed name, the dot of every higher-ranked
    /// candidate, the keep-out rectangles (the card) and the screen edge. A name never collides with its
    /// own dot. At most 12 names.
    ///
    /// The layout knows nothing about Browsing or Planning: the caller passes only the candidates that may
    /// be named (in Planning, no rest or towns). A candidate with `depth` of 0 or less is on the far
    /// side: not drawn, so it blocks nothing. One between 0 and `rimDepth` is drawn and blocks, but is
    /// not named.
    ///
    /// `previous` holds the spots of the names placed last time. At rest, a placed name tries its old
    /// spot first, so names do not jitter. Above `stillSpeedPtPerSec` a name keeps its old spot if it
    /// still fits and is removed if it does not; none is moved or added.
    public static func place(candidates: [LabelCandidate], zoom: Double, screen: ScreenRect, keepOut: [ScreenRect],
                             previous: [String: LabelSpot], cameraSpeedPtPerSec: Double) -> [PlacedLabel] {
        let ranked = candidates.sorted(by: ranksBefore)
        let moving = cameraSpeedPtPerSec > stillSpeedPtPerSec
        var placed: [PlacedLabel] = []
        for (rank, candidate) in ranked.enumerated() {
            guard placed.count < maxNames, candidate.depth > rimDepth,
                  candidate.kind != .town || zoom >= townZoom
            else { continue }
            let old = previous[candidate.id]
            if moving && old == nil { continue }
            let spots = moving ? old.map { [$0] } ?? [] : order(startingAt: old)
            for spot in spots {
                let rect = self.rect(of: candidate, at: spot)
                if fits(rect, screen: screen, keepOut: keepOut, placed: placed, higher: ranked[..<rank]) {
                    placed.append(PlacedLabel(id: candidate.id, spot: spot, rect: rect))
                    break
                }
            }
        }
        return placed
    }

    private static func ranksBefore(_ a: LabelCandidate, _ b: LabelCandidate) -> Bool {
        if a.kind != b.kind { return a.kind.rawValue < b.kind.rawValue }
        if a.sortKey != b.sortKey { return a.sortKey > b.sortKey }
        return a.id < b.id
    }

    private static func order(startingAt old: LabelSpot?) -> [LabelSpot] {
        guard let old else { return LabelSpot.allCases }
        return [old] + LabelSpot.allCases.filter { $0 != old }
    }

    /// The name's rect: `spotGapPt` from the dot's edge; right and left centred vertically on the dot,
    /// above and below centred horizontally.
    private static func rect(of c: LabelCandidate, at spot: LabelSpot) -> ScreenRect {
        let reach = c.dotRadius + spotGapPt
        let x: Double, y: Double
        switch spot {
        case .right: (x, y) = (c.point.x + reach, c.point.y - c.height / 2)
        case .left: (x, y) = (c.point.x - reach - c.width, c.point.y - c.height / 2)
        case .above: (x, y) = (c.point.x - c.width / 2, c.point.y - reach - c.height)
        case .below: (x, y) = (c.point.x - c.width / 2, c.point.y + reach)
        }
        return ScreenRect(x: x, y: y, width: c.width, height: c.height)
    }

    private static func fits(_ rect: ScreenRect, screen: ScreenRect, keepOut: [ScreenRect], placed: [PlacedLabel],
                             higher: ArraySlice<LabelCandidate>) -> Bool {
        let pad = paddingPt
        guard rect.x >= screen.x + pad, rect.x + rect.width <= screen.x + screen.width - pad,
              rect.y >= screen.y + pad, rect.y + rect.height <= screen.y + screen.height - pad
        else { return false }
        if keepOut.contains(where: { collide(rect, $0) }) { return false }
        if placed.contains(where: { collide(rect, $0.rect) }) { return false }
        // The dots of higher-ranked candidates that are drawn (not on the far side). A candidate's own
        // dot is never in `higher`.
        return !higher.contains { $0.depth > 0 && collide(rect, dot(of: $0)) }
    }

    private static func dot(of c: LabelCandidate) -> ScreenRect {
        ScreenRect(x: c.point.x - c.dotRadius, y: c.point.y - c.dotRadius, width: 2 * c.dotRadius,
                   height: 2 * c.dotRadius)
    }

    /// Whether the gap between the two is under the padding, on both axes. A gap of exactly the padding is fine.
    private static func collide(_ a: ScreenRect, _ b: ScreenRect) -> Bool {
        let gapX = max(b.x - (a.x + a.width), a.x - (b.x + b.width))
        let gapY = max(b.y - (a.y + a.height), a.y - (b.y + b.height))
        return gapX < paddingPt && gapY < paddingPt
    }
}
