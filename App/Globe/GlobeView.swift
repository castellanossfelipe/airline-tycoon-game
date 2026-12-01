import JBGeo
import JBWorld
import SwiftUI

/// The turning globe: the place under your finger stays under it, it coasts when you let go, and taps
/// select or zoom.
struct GlobeView: View {
    /// Draw times over the globe, for the phone checks (Software Design 8).
    static let showsFrameStats = false

    let scene: GlobeScene
    let theme: GlobeTheme
    let motion: GlobeMotion
    let recorder: FrameRecorder
    /// Told of a single tap, with the view it landed in.
    var onTap: (ScreenPoint, GlobeViewport) -> Void = { _, _ in }
    /// Where a drag may draw a route from; nil if none may.
    var drawRequest: () -> DrawRequest? = { nil }
    var onPlan: (RouteDrawing<AirportID>.Plan) -> Void = { _ in }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Kept in state for the label texts it holds.
    @State private var renderer = CanvasGlobeRenderer()

    var body: some View {
        GeometryReader { geometry in
            let viewport = viewport(of: geometry.size)
            // Frames run only while something moves by itself.
            TimelineView(.animation(paused: !motion.needsFrames)) { timeline in
                renderer.view(of: scene, camera: motion.camera, theme: theme, recorder: recorder)
                    .onChange(of: timeline.date) { _, date in motion.frame(at: date, in: viewport) }
            }
            .contentShape(.rect)
            .gesture(GlobeTouchDown(motion: motion))
            .gesture(GlobeDrag(motion: motion, viewport: viewport, reduceMotion: reduceMotion,
                               drawRequest: drawRequest, onPlan: onPlan))
            .gesture(GlobePinch(motion: motion, viewport: viewport))
            .gesture(GlobeTap(motion: motion) { onTap($0, viewport) })
            .gesture(GlobeDoubleTap(motion: motion, viewport: viewport, reduceMotion: reduceMotion))
            .gesture(GlobeTwoFingerTap(motion: motion, viewport: viewport, reduceMotion: reduceMotion))
        }
        .background(theme.background)
        .ignoresSafeArea()
        .accessibilityLabel("Globe")
        .overlay(alignment: .top) {
            if Self.showsFrameStats {
                FrameHUD(recorder: recorder, lastZoom: motion.lastZoom)
            }
        }
    }

    private func viewport(of size: CGSize) -> GlobeViewport {
        GlobeViewport(width: size.width, height: size.height, globeRadius: renderer.globeRadius(in: size))
    }
}
