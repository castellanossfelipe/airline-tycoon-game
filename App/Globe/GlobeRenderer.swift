import JBGeo
import SwiftUI

/// What to draw, in globe coordinates. No drawing types, so another renderer can take it.
struct GlobeScene: Equatable, Sendable {
    struct Arc: Equatable, Sendable {
        var from: LatLon
        var to: LatLon
        /// 0.4 for a route outside the selected airport's focus; its width 1.5 times for one inside (16.2).
        var opacity = 1.0
        var widthFactor = 1.0
    }

    struct Ring: Equatable, Sendable {
        var centre: LatLon
        var radiusKm: Double
    }

    /// An airport the globe may draw. Only charted and just-beyond airports are given (Systems Detail 4.5);
    /// the dot, its tone and its name follow from these (16.2).
    struct Airport: Equatable, Sendable {
        var id: String
        var position: Vector3
        var city: String
        var isTown = false
        var population = 0.0
        var state: ReachState = .charted
        var isYours = false
        var inReach = false
        /// Just beyond for the plane being planned with: the accent while planning.
        var isJustBeyondForPlane = false
        /// Just beyond only for the band: a broken ring.
        var isBandOnly = false
        /// On a route of the selected airport, with no plane to plan with: full ink.
        var isOnSelectedRoute = false
        var isSelected = false
        /// What a name goes by (16.2 item 2), nil if it may not be named now.
        var nameKind: LabelKind?
        var sortKey = 0.0
        /// "+340 km" for a just-beyond city; nil for one the band blocks (it gets a broken ring, no word).
        var gapText: String?

        /// The words of its name: the city, and the gap for a city just beyond.
        var label: String { gapText.map { "\(city) \($0)" } ?? city }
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
    var airports: [Airport] = []
    /// Cities being drawn in, by id: how far in each is (Systems Detail 16.7 item 9). The others are 1.
    var cityOpacity: [String: Double] = [:]
    /// What the design in the workshop would chart, as dim light (4.5 item 7). Not pickable, never named.
    var previewLights: [Vector3] = []
    var dotMode: DotMode = .browsing
    /// Where cards cover the globe; names keep clear of them.
    var keepOut: [ScreenRect] = []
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

    func view(of scene: GlobeScene, camera: GlobeCamera, theme: GlobeTheme, recorder: FrameRecorder,
              reduceMotion: Bool) -> Body
}
