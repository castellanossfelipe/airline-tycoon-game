import JBGeo
import SwiftUI

/// The turning globe: the place under your finger stays under it, it coasts when you let go, and taps zoom.
struct GlobeView: View {
    let scene: GlobeScene
    let theme: GlobeTheme
    let motion: GlobeMotion
    let recorder: FrameRecorder
    /// Told the size of the view in the globe's terms, at the start and when it changes.
    var onViewport: (GlobeViewport) -> Void = { _ in }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Kept in state for the label texts it holds.
    @State private var renderer = CanvasGlobeRenderer()

    var body: some View {
        GeometryReader { geometry in
            let viewport = viewport(of: geometry.size)
            // Frames run only while the globe moves by itself.
            TimelineView(.animation(paused: !motion.isMoving)) { timeline in
                renderer.view(of: scene, camera: motion.camera, theme: theme, recorder: recorder)
                    .onChange(of: timeline.date) { _, date in motion.frame(at: date, in: viewport) }
            }
            .contentShape(.rect)
            .gesture(GlobeTouchDown(motion: motion))
            .gesture(GlobeDrag(motion: motion, viewport: viewport, reduceMotion: reduceMotion))
            .gesture(GlobePinch(motion: motion, viewport: viewport))
            .gesture(GlobeDoubleTap(motion: motion, viewport: viewport, reduceMotion: reduceMotion))
            .gesture(GlobeTwoFingerTap(motion: motion, viewport: viewport, reduceMotion: reduceMotion))
            .onChange(of: viewport, initial: true) { _, viewport in onViewport(viewport) }
        }
        .background(theme.background)
        .ignoresSafeArea()
        .accessibilityLabel("Globe")
    }

    private func viewport(of size: CGSize) -> GlobeViewport {
        GlobeViewport(width: size.width, height: size.height, globeRadius: renderer.globeRadius(in: size))
    }
}
