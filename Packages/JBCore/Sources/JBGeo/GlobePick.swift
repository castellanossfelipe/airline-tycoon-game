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

    /// Of the candidates drawn within `radiusPt` of the touch, the one with the lowest screen
    /// distance ÷ weight. The first of equals wins.
    public static func pick<ID>(at touch: ScreenPoint, among candidates: [PickCandidate<ID>],
                                camera: GlobeCamera, viewport: GlobeViewport,
                                radiusPt: Double = radiusPt) -> ID? {
        var best: (id: ID, score: Double)?
        for candidate in candidates {
            guard let point = camera.screenPoint(of: candidate.place, in: viewport) else { continue }
            let distance = hypot(point.x - touch.x, point.y - touch.y)
            guard distance <= radiusPt else { continue }
            let score = distance / candidate.weight
            if score < best?.score ?? .infinity { best = (candidate.id, score) }
        }
        return best?.id
    }
}
