import Foundation
import JBGeo
import JBWorld
import Observation
#if DEBUG
import OSLog
#endif

/// What last zoomed the globe, for the frame-stats overlay.
struct LastZoom: Equatable {
    enum Source: String {
        case doubleTap = "double-tap"
        case twoFingerTap = "two-finger tap"
        case pinch
    }

    var source: Source
    /// Asked for, before the zoom limits. Under 1 is zooming out.
    var factor: Double
    /// Counts zooms since launch, so a new one shows even if it looks like the last.
    var number: Int

    var summary: String {
        String(format: "zoom #%d: %@ ×%.2f", number, source.rawValue, factor)
    }
}

/// Where a drag may draw a route from, and what it can snap to.
struct DrawRequest {
    var selected: AirportID
    var candidates: [PickCandidate<AirportID>]
}

/// A line lifted on an airport, and the others the finger may have meant.
struct LiftedPlan {
    var plan: RouteDrawing<AirportID>.Plan
    var alsoHere: [AirportID]
}

/// A route just opened, on its way from pen to ink.
struct Settling: Equatable {
    var from: AirportID
    var to: AirportID
    /// 0 is pen, 1 is ink.
    var progress = 0.0
    /// [tune]
    static let seconds = 0.4
}

/// What the touches do to the camera (Systems Detail 16.1, items 4 to 8). The math is JBGeo's;
/// this keeps track of one gesture at a time and of the movement after it.
@Observable
final class GlobeMotion {
    private(set) var camera: GlobeCamera
    private(set) var coast: GlobeCoast?
    private(set) var zooming: GlobeZoomAnimation?
    private(set) var lastZoom: LastZoom?
    /// The route being drawn; nil while no finger draws one.
    private(set) var drawing: RouteDrawing<AirportID>?
    /// The place under the drawing finger, where the pen ends with no snap.
    private(set) var penPlace: LatLon?
    /// The drawing finger is near the rim or the screen edge.
    private(set) var edgeTurning = false
    private(set) var settling: Settling?

    /// Whether the camera moves by itself.
    var isMoving: Bool { coast != nil || zooming != nil || edgeTurning }

    /// Whether frames have to run.
    var needsFrames: Bool { isMoving || settling != nil }

    /// Whether the touches on the glass have so far neither turned nor pinched the globe.
    var mayBeTap: Bool { !movedGlobe && !hadTwoFingers && !stoppedMovement }

    // Bookkeeping that draws nothing.
    @ObservationIgnored private var landed: ScreenPoint?
    @ObservationIgnored private var hadTwoFingers = false
    /// These touches have turned or pinched the globe, so they are no tap.
    @ObservationIgnored private var movedGlobe = false
    /// These touches stopped a coast or a zoom: that is all they do (Systems Detail 16.1).
    @ObservationIgnored private var stoppedMovement = false
    @ObservationIgnored private var grabbed: (point: ScreenPoint, fingers: Int)?
    @ObservationIgnored private var samples: [CameraSample] = []
    @ObservationIgnored private var candidates: [PickCandidate<AirportID>] = []
    @ObservationIgnored private var lastFrame = Date.distantPast

    init(camera: GlobeCamera) {
        self.camera = camera
    }

    /// Turns to a place at once, stopping any movement.
    func show(_ camera: GlobeCamera) {
        coast = nil
        zooming = nil
        self.camera = camera
    }

    /// The first finger of a gesture is on the glass.
    func touchDown(at point: ScreenPoint) {
        stoppedMovement = isMoving
        coast = nil
        zooming = nil
        landed = point
        hadTwoFingers = false
        movedGlobe = false
        grabbed = nil
        samples = []
        stopDrawing()
    }

    func secondFingerLanded() {
        #if DEBUG
        if drawing != nil { Self.log.notice("drag: pen given up, a second finger landed") }
        #endif
        hadTwoFingers = true
        // A second finger gives up the line.
        stopDrawing()
    }

    /// The drag is recognised, a little way from where the finger landed. `stillTime` is the last
    /// moment the finger was still there.
    func dragBegan(at point: ScreenPoint, fingers: Int, stillTime: Double, time: Double, draw: DrawRequest?,
                   in viewport: GlobeViewport) {
        // A drag is only recognised once the fingers have gone further than a tap's do.
        movedGlobe = true
        // One finger that landed on the selected airport draws; anything else turns the globe.
        let line: RouteDrawing<AirportID>? = if fingers == 1, !hadTwoFingers, let landed, let draw {
            RouteDrawing(touch: landed, selected: draw.selected, among: draw.candidates, camera: camera,
                         viewport: viewport, startRadiusPt: RouteDrawing<AirportID>.thumbStartRadiusPt)
        } else {
            nil
        }
        #if DEBUG
        logDrag(fingers: fingers, draw: draw, drew: line != nil, in: viewport)
        #endif
        if let line, let draw {
            drawing = line
            candidates = draw.candidates
            movePen(to: point, in: viewport)
            return
        }
        samples = [CameraSample(timeSeconds: stillTime, centre: camera.centre)]
        // One finger takes hold of what it landed on. Two take hold where they are now.
        if fingers == 1, !hadTwoFingers, let landed {
            grabbed = (landed, 1)
        } else {
            grabbed = nil
        }
        dragMoved(to: point, fingers: fingers, time: time, in: viewport)
    }

    func dragMoved(to point: ScreenPoint, fingers: Int, time: Double, in viewport: GlobeViewport) {
        if fingers > 1 {
            hadTwoFingers = true
            stopDrawing()
        }
        if drawing != nil {
            movePen(to: point, in: viewport)
            return
        }
        // A finger landing or lifting moves the midpoint; take hold again without turning.
        if let grabbed, grabbed.fingers == fingers {
            camera.grab(from: grabbed.point, to: point, in: viewport)
        }
        grabbed = (point, fingers)
        record(time)
    }

    /// The plan, if a line was lifted on an airport.
    func dragEnded(time: Double, reduceMotion: Bool, in viewport: GlobeViewport) -> LiftedPlan? {
        if let line = drawing {
            let alsoHere = line.alternatives(at: line.finger, among: candidates, camera: camera, viewport: viewport)
            #if DEBUG
            let snap = line.snap?.code ?? "none"
            let others = alsoHere.map(\.code).joined(separator: " ")
            let zoom = String(format: "%.1f", camera.zoom)
            Self.log.notice("""
                lift: snap \(snap, privacy: .public), also here [\(others, privacy: .public)], \
                zoom \(zoom, privacy: .public)
                """)
            #endif
            stopDrawing()
            return line.lift().map { LiftedPlan(plan: $0, alsoHere: alsoHere) }
        }
        grabbed = nil
        record(time)
        guard !reduceMotion, !hadTwoFingers else { return nil }
        coast = GlobeCoast(samples: samples, zoom: camera.zoom, viewport: viewport)
        lastFrame = .now
        return nil
    }

    /// The system took the touches away: no line and no coast.
    func dragCancelled() {
        stopDrawing()
        grabbed = nil
    }

    /// Starts the pen turning to ink.
    func settle(from: AirportID, to: AirportID) {
        settling = Settling(from: from, to: to)
        lastFrame = .now
    }

    /// `midpoint` is between the fingers now; `factor` is the change of their spread.
    func pinched(by factor: Double, about midpoint: ScreenPoint, isNew: Bool, in viewport: GlobeViewport) {
        hadTwoFingers = true
        movedGlobe = true
        if !isNew, lastZoom?.source == .pinch {
            lastZoom?.factor *= factor
        } else {
            tag(.pinch, factor: factor)
        }
        // Zoom about where the drag last held, so its next step carries on from the same place.
        camera.zoom(by: factor, about: grabbed?.point ?? midpoint, in: viewport)
    }

    func doubleTapped(at point: ScreenPoint, reduceMotion: Bool, in viewport: GlobeViewport) {
        tag(.doubleTap, factor: 2)
        zoom(by: 2, about: point, reduceMotion: reduceMotion, in: viewport)
    }

    func twoFingerTapped(at midpoint: ScreenPoint, reduceMotion: Bool, in viewport: GlobeViewport) {
        // A short pinch or drag can pass for a tap too.
        guard !movedGlobe else { return }
        tag(.twoFingerTap, factor: 0.5)
        zoom(by: 0.5, about: midpoint, reduceMotion: reduceMotion, in: viewport)
    }

    /// Moves the coast, the zoom, the edge turn or the ink on to the frame at `date`.
    func frame(at date: Date, in viewport: GlobeViewport) {
        let seconds = max(0, date.timeIntervalSince(lastFrame))
        lastFrame = max(date, lastFrame)
        if var coasting = coast {
            coasting.advance(&camera, by: seconds)
            coast = coasting.isFinished ? nil : coasting
        }
        if var animation = zooming {
            animation.advance(&camera, by: seconds, in: viewport)
            zooming = animation.isFinished ? nil : animation
        }
        if edgeTurning, let line = drawing {
            EdgeTurn.turn(&camera, finger: line.finger, in: viewport, seconds: seconds)
            // The globe has turned under the finger, so the snap is checked again.
            movePen(to: line.finger, in: viewport)
        }
        if var ink = settling {
            ink.progress += seconds / Settling.seconds
            settling = ink.progress >= 1 ? nil : ink
        }
    }

    #if DEBUG
    @ObservationIgnored private static let log = Logger(subsystem: "JustBeyond", category: "Drag")

    /// Why a drag drew or turned the globe, for the phone check.
    private func logDrag(fingers: Int, draw: DrawRequest?, drew: Bool, in viewport: GlobeViewport) {
        var distance = "-"
        if let landed, let draw, let place = draw.candidates.first(where: { $0.id == draw.selected })?.place,
           let dot = camera.screenPoint(of: place, in: viewport) {
            distance = String(format: "%.1f", hypot(landed.x - dot.x, landed.y - dot.y))
        }
        let outcome = if drew {
            "pen"
        } else if landed == nil {
            "globe: noLanded"
        } else if fingers > 1 || hadTwoFingers {
            "globe: twoFingers"
        } else if draw == nil {
            "globe: noDrawable"
        } else {
            "globe: outsideRadius"
        }
        let two = hadTwoFingers
        Self.log.notice("""
            drag: \(distance, privacy: .public) pt from the dot, fingers \(fingers), \
            hadTwoFingers \(two), \(outcome, privacy: .public)
            """)
    }
    #endif

    private func movePen(to finger: ScreenPoint, in viewport: GlobeViewport) {
        guard let line = drawing else { return }
        drawing = line.steer(to: finger, among: candidates, camera: camera, viewport: viewport)
        penPlace = camera.nearestPlace(to: finger, in: viewport)
        let turning = EdgeTurn.degreesPerSecond(finger: finger, zoom: camera.zoom, viewport: viewport) > 0
        if turning, !edgeTurning { lastFrame = .now }
        edgeTurning = turning
    }

    private func stopDrawing() {
        drawing = nil
        penPlace = nil
        edgeTurning = false
        candidates = []
    }

    private func zoom(by factor: Double, about point: ScreenPoint, reduceMotion: Bool, in viewport: GlobeViewport) {
        coast = nil
        var animation = GlobeZoomAnimation(factor: factor, about: point, from: camera)
        if reduceMotion {
            animation.advance(&camera, by: GlobeZoomAnimation.seconds, in: viewport)
        } else {
            zooming = animation
            lastFrame = .now
        }
    }

    private func tag(_ source: LastZoom.Source, factor: Double) {
        lastZoom = LastZoom(source: source, factor: factor, number: (lastZoom?.number ?? 0) + 1)
    }

    private func record(_ time: Double) {
        samples.append(CameraSample(timeSeconds: time, centre: camera.centre))
        // The coast only looks back 80 ms; this is far more than that.
        if samples.count > 64 { samples.removeFirst(samples.count - 64) }
    }
}
