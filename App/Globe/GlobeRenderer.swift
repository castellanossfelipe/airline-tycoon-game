import JBGeo
import SwiftUI

/// What to draw, in globe coordinates. No drawing types, so another renderer can take it.
struct GlobeScene: Equatable, Sendable {
    struct Arc: Equatable, Sendable {
        var from: LatLon
        var to: LatLon
    }

    struct Ring: Equatable, Sendable {
        var centre: LatLon
        var radiusKm: Double
    }

    struct Dot: Equatable, Sendable {
        enum Kind: Sendable {
            case other, yours, selected
        }

        var position: Vector3
        var kind: Kind
    }

    struct Label: Equatable, Sendable {
        var text: String
        /// Worked out once, so a frame needs no trigonometry for it.
        var position: Vector3
    }

    var coastlines: Coastline
    var arcs: [Arc] = []
    var rings: [Ring] = []
    /// Rings whose reach differs with the bearing, already as closed lines of points.
    var shapedRings: [[Vector3]] = []
    var dots: [Dot] = []
    var planes: [Vector3] = []
    /// The line being planned.
    var pen: [Vector3] = []
    /// The parts of it the band breaks.
    var broken: [[Vector3]] = []
    /// A ring round the airport the pen holds on to.
    var snap: Vector3?
    /// The stops pinned while drawing, their rings filled.
    var pinned: [Vector3] = []
    /// The airport a line may be drawn from, ringed at the size of its touch target.
    var handle: Vector3?
    /// The end bar of the card's line, which adds a stop after the tip (Systems Detail 16.3 item 5). Its
    /// spot depends on the view, so the renderer works it out.
    var endBar: EndBar?
    /// A route just opened, drawn as ink this far over its pen line.
    var settling: [Vector3] = []
    var inked = 1.0
    var labels: [Label] = []
    /// Words on the pen line, in the pen's red on a white backing.
    var captions: [Label] = []
}

extension GlobeScene {
    struct EndBar: Equatable {
        /// The stops of the line.
        var places: [LatLon]
        /// Where the route card covers the screen.
        var card: ScreenRect?
        var maxStops: Int
    }
}

/// Draws a scene as seen by `camera`. Canvas first; Metal is gate G0's fallback.
protocol GlobeRenderer {
    associatedtype Body: View

    /// The globe's radius in points at zoom 1, in a view of this size. Drags are measured against it.
    func globeRadius(in size: CGSize) -> Double

    func view(of scene: GlobeScene, camera: GlobeCamera, theme: GlobeTheme, recorder: FrameRecorder) -> Body
}
