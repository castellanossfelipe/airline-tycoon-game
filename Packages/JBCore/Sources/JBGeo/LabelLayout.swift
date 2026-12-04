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

public enum LabelLayout {
    public static let rimDepth = 0.0

    public static func place(candidates: [LabelCandidate], zoom: Double, screen: ScreenRect, keepOut: [ScreenRect],
                             previous: [String: LabelSpot], cameraSpeedPtPerSec: Double) -> [PlacedLabel] {
        []
    }
}
