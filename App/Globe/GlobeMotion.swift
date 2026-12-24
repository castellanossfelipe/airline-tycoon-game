import Foundation
import JBGeo
import JBWorld
import Observation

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
    /// The line on the route card, start to tip; empty while no card is up.
    var line: [AirportID] = []
    /// Where those stops are.
    var places: [LatLon] = []
    /// Where the route card covers the screen.
    var card: ScreenRect?
    var maxStops = 6
}

/// A line lifted on an airport, and the others the finger may have meant.
struct LiftedPlan {
    var plan: RouteDrawing<AirportID>.Plan
    var alsoHere: [AirportID]
    /// The lift changed the line: a spring back, a refusal and a stray touch do not.
    var changed: Bool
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
    /// Whether a measuring run (`-jbStress`) is under way. Changes only as one starts and stops.
    private(set) var isRunning = false
    /// Counts the runs that lasted their whole time, so that one ending can be noticed.
    private(set) var finishedRuns = 0

    /// Whether the camera moves by itself.
    var isMoving: Bool { coast != nil || zooming != nil || edgeTurning || isRunning }

    /// Whether frames have to run.
    var needsFrames: Bool { isMoving || settling != nil || drawing != nil }

    /// Whether the touches on the glass have so far neither turned nor pinched the globe.
    var mayBeTap: Bool { !movedGlobe && !hadTwoFingers && !stoppedMovement && !wasDoubleTap }

    // Bookkeeping that draws nothing.
    @ObservationIgnored private var landed: ScreenPoint?
    @ObservationIgnored private var hadTwoFingers = false
    /// These touches have turned or pinched the globe, so they are no tap.
    @ObservationIgnored private var movedGlobe = false
    /// These touches stopped a coast or a zoom: that is all they do (Systems Detail 16.1).
    @ObservationIgnored private var stoppedMovement = false
    /// A double-tap was recognised for this touch: it never also counts as a single tap, whichever recogniser
    /// fires first (16.3 item 6). The next touch down clears it.
    @ObservationIgnored private var wasDoubleTap = false
    @ObservationIgnored private var grabbed: (point: ScreenPoint, fingers: Int)?
    @ObservationIgnored private var samples: [CameraSample] = []
    @ObservationIgnored private var candidates: [PickCandidate<AirportID>] = []
    @ObservationIgnored private var lastFrame = Date.distantPast
    /// The globe moving by itself, during a run.
    @ObservationIgnored private var spin: GlobeSpin?
    @ObservationIgnored private var spinSecondsLeft = 0.0

    init(camera: GlobeCamera) {
        self.camera = camera
    }

    /// Turns to a place at once, stopping any movement.
    func show(_ camera: GlobeCamera) {
        coast = nil
        zooming = nil
        stopRun()
        self.camera = camera
    }

    /// Moves the globe by itself for `seconds`. Any touch of the globe stops it.
    func run(_ spin: GlobeSpin, for seconds: Double) {
        coast = nil
        zooming = nil
        self.spin = spin
        isRunning = true
        spinSecondsLeft = seconds
        lastFrame = .now
    }

    func stopRun() {
        spin = nil
        // Only on a change: every touch comes through here.
        if isRunning { isRunning = false }
    }

    /// The first finger of a gesture is on the glass.
    func touchDown(at point: ScreenPoint) {
        stoppedMovement = isMoving
        wasDoubleTap = false
        coast = nil
        zooming = nil
        stopRun()
        landed = point
        hadTwoFingers = false
        movedGlobe = false
        grabbed = nil
        samples = []
        stopDrawing()
    }

    func secondFingerLanded() {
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
        // One finger that landed on a handle of the card's line, or on the selected airport, draws; anything
        // else turns the globe. A handle wins over the airport (Systems Detail 16.3 item 5).
        let line: RouteDrawing<AirportID>? = if fingers == 1, !hadTwoFingers, let landed, let draw {
            lineTouched(by: landed, for: draw, in: viewport)
        } else {
            nil
        }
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

    /// What a touch at `touch` takes hold of: a handle of the card's line, else a fresh leg from the
    /// selected airport, else nothing.
    private func lineTouched(by touch: ScreenPoint, for draw: DrawRequest,
                             in viewport: GlobeViewport) -> RouteDrawing<AirportID>? {
        var line: RouteDrawing<AirportID>?
        if draw.line.count >= 2 {
            let handles = RouteDrawing<AirportID>.handles(of: draw.places, camera: camera, viewport: viewport,
                                                          card: draw.card, maxStops: draw.maxStops)
            if let target = handles.target(at: touch) {
                line = RouteDrawing(editing: draw.line, target: target, touch: touch, maxStops: draw.maxStops)
            }
        }
        line = line ?? RouteDrawing(touch: touch, selected: draw.selected, among: draw.candidates, camera: camera,
                                    viewport: viewport,
                                    startRadiusPt: RouteDrawing<AirportID>.thumbStartRadiusPt,
                                    maxStops: draw.maxStops, keeping: draw.line)
        return line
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
            stopDrawing()
            return line.lift().map { LiftedPlan(plan: $0, alsoHere: alsoHere, changed: line.changesLine) }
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
        wasDoubleTap = true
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
        if var spinning = spin {
            spinning.advance(&camera, by: seconds)
            spinSecondsLeft -= seconds
            spin = spinning
            if spinSecondsLeft <= 0 {
                stopRun()
                finishedRuns += 1
            }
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

    private func movePen(to finger: ScreenPoint, in viewport: GlobeViewport) {
        guard let line = drawing else { return }
        let steered = line.steer(to: finger, among: candidates, camera: camera, viewport: viewport)
        drawing = steered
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
