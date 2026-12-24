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
    /// Cities being drawn in, with the time they began (Systems Detail 16.7 item 9); nil if none.
    var reveal: (steps: [ChartingReveal.Step], startedAt: Date)?
    /// Told of a single tap, with the view it landed in.
    var onTap: (ScreenPoint, GlobeViewport) -> Void = { _, _ in }
    /// Told of a double-tap, which also zooms.
    var onDoubleTap: () -> Void = {}
    /// Where a drag may draw a route from; nil if none may.
    var drawRequest: () -> DrawRequest? = { nil }
    var onPlan: (LiftedPlan) -> Void = { _ in }
    /// The verdict to float by the drawing finger (Systems Detail 16.3, item 3).
    var fingerChip: String?
    /// The screen's top safe area, which the chip keeps clear of.
    var topInset: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Kept in state for the label texts it holds.
    @State private var renderer = CanvasGlobeRenderer()
    /// Frames keep running for a moment after the camera or the airports change, so that names can be placed
    /// once the camera rests and can fade in (Systems Detail 16.2 item 3).
    @State private var settling = false
    @State private var settleTask: Task<Void, Never>?
    private static let settleSeconds = 0.4

    var body: some View {
        GeometryReader { geometry in
            let viewport = viewport(of: geometry.size)
            // Frames run only while something moves by itself.
            TimelineView(.animation(paused: !(motion.needsFrames || settling))) { timeline in
                renderer.view(of: scene(at: timeline.date), camera: motion.camera, theme: theme, recorder: recorder,
                              reduceMotion: reduceMotion)
                    .onChange(of: timeline.date) { _, date in motion.frame(at: date, in: viewport) }
            }
            .onChange(of: motion.camera) { keepFramesRunningAwhile() }
            .onChange(of: scene.airports) { keepFramesRunningAwhile() }
            .onChange(of: reveal?.startedAt) { keepFramesRunningAwhile(seconds: ChartingReveal.totalS + 0.2) }
            .contentShape(.rect)
            .gesture(GlobeTouchDown(motion: motion))
            .gesture(GlobeDrag(motion: motion, viewport: viewport, reduceMotion: reduceMotion,
                               drawRequest: drawRequest, onPlan: onPlan))
            .gesture(GlobePinch(motion: motion, viewport: viewport))
            .gesture(GlobeTap(motion: motion) { onTap($0, viewport) })
            .gesture(GlobeDoubleTap(motion: motion, viewport: viewport, reduceMotion: reduceMotion,
                                    action: onDoubleTap))
            .gesture(GlobeTwoFingerTap(motion: motion, viewport: viewport, reduceMotion: reduceMotion))
            .overlay(alignment: .topLeading) {
                if let fingerChip, let finger = motion.drawing?.finger {
                    FingerChip(text: fingerChip, finger: CGPoint(x: finger.x, y: finger.y),
                               width: geometry.size.width, topInset: topInset)
                }
            }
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

    /// The scene with the cities being drawn in at their opacity for this frame.
    private func scene(at date: Date) -> GlobeScene {
        guard let reveal else { return scene }
        let seconds = date.timeIntervalSince(reveal.startedAt)
        guard seconds < ChartingReveal.totalS else { return scene }
        var drawn = scene
        drawn.cityOpacity = Dictionary(uniqueKeysWithValues: reveal.steps.map { ($0.id, $0.opacity(at: seconds)) })
        return drawn
    }

    private func keepFramesRunningAwhile(seconds: Double = settleSeconds) {
        settling = true
        settleTask?.cancel()
        settleTask = Task {
            try? await Task.sleep(for: .seconds(seconds))
            if !Task.isCancelled { settling = false }
        }
    }

    private func viewport(of size: CGSize) -> GlobeViewport {
        GlobeViewport(width: size.width, height: size.height, globeRadius: renderer.globeRadius(in: size))
    }
}

/// A line in a small pill above the finger, or below it near the top. It takes no touches.
private struct FingerChip: View {
    let text: String
    let finger: CGPoint
    let width: CGFloat
    let topInset: CGFloat
    @State private var size = CGSize.zero

    var body: some View {
        // Above the thumb, or below it near the top edge: JBGeo's rule (Systems Detail 16.3 item 3).
        let spot = FingerChipPlacement.position(finger: ScreenPoint(x: finger.x, y: finger.y),
                                                chipWidth: size.width, screenWidth: width, topInset: topInset)
        Text(text)
            .font(.footnote.monospacedDigit().bold())
            .foregroundStyle(.black)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.white.opacity(0.95), in: .capsule)
            .fixedSize()
            .onGeometryChange(for: CGSize.self, of: \.size) { size = $0 }
            .position(x: spot.x, y: spot.y)
            .allowsHitTesting(false)
    }
}
