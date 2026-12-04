import Foundation

/// Something drawn on the globe that a tap can select.
public struct PickCandidate<ID: Sendable>: Sendable {
    public var id: ID
    public var place: LatLon
    public var weight: Double

    public init(id: ID, place: LatLon, weight: Double) {
        self.id = id
        self.place = place
        self.weight = weight
    }
}

extension PickCandidate: Equatable where ID: Equatable {}
extension PickCandidate: Codable where ID: Codable {}

/// Systems Detail 16.3, item 1.
public enum GlobePick {
    /// [tune]
    public static let radiusPt = 30.0

    /// How many other airports the "Also here" chips offer. [tune]
    public static let alsoHereLimit = 3

    /// The candidates drawn within `radiusPt` of the touch, best first: lowest screen distance ÷ weight.
    /// Equal scores keep the order given. The first is the pick and the next few are the "Also here" chips,
    /// so both come from this one ranking and cannot disagree (16.3 items 1 and 2). A candidate of weight 0
    /// is never in it.
    public static func ranked<ID>(at touch: ScreenPoint, among candidates: [PickCandidate<ID>],
                                  camera: GlobeCamera, viewport: GlobeViewport,
                                  radiusPt: Double = radiusPt) -> [ID] {
        var scored: [(id: ID, score: Double, order: Int)] = []
        for (order, candidate) in candidates.enumerated() {
            guard let point = camera.screenPoint(of: candidate.place, in: viewport) else { continue }
            let distance = hypot(point.x - touch.x, point.y - touch.y)
            guard distance <= radiusPt else { continue }
            let score = distance / candidate.weight
            guard score.isFinite else { continue }
            scored.append((candidate.id, score, order))
        }
        scored.sort { $0.score != $1.score ? $0.score < $1.score : $0.order < $1.order }
        return scored.map(\.id)
    }

    /// Of the candidates drawn within `radiusPt` of the touch, the one with the lowest screen
    /// distance ÷ weight. The first of equals wins.
    public static func pick<ID>(at touch: ScreenPoint, among candidates: [PickCandidate<ID>],
                                camera: GlobeCamera, viewport: GlobeViewport,
                                radiusPt: Double = radiusPt) -> ID? {
        ranked(at: touch, among: candidates, camera: camera, viewport: viewport, radiusPt: radiusPt).first
    }

    /// The next best candidates after the pick, for the airport card's "Also here" chips: up to `limit`.
    public static func alsoHere<ID>(at touch: ScreenPoint, among candidates: [PickCandidate<ID>],
                                    camera: GlobeCamera, viewport: GlobeViewport,
                                    radiusPt: Double = radiusPt, limit: Int = alsoHereLimit) -> [ID] {
        Array(ranked(at: touch, among: candidates, camera: camera, viewport: viewport, radiusPt: radiusPt)
            .dropFirst().prefix(max(0, limit)))
    }
}
