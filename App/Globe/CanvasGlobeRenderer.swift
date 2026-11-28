import JBGeo
import SwiftUI

/// The globe as a flat disc drawn with SwiftUI `Canvas`.
struct CanvasGlobeRenderer: GlobeRenderer {
    func globeRadius(in size: CGSize) -> Double {
        max(1, min(size.width, size.height) / 2 - 8)
    }

    func view(of scene: GlobeScene, camera: GlobeCamera, recorder: FrameRecorder) -> some View {
        Canvas { context, size in
            // Everything done per frame is inside the timing, so the HUD sees all of it.
            recorder.time {
                draw(scene, camera: camera, in: &context, size: size)
            }
        }
    }

    private func draw(_ scene: GlobeScene, camera: GlobeCamera, in context: inout GraphicsContext,
                      size: CGSize) -> DrawnView {
        // Worked out once for the frame, and used for every line.
        let axes = OrthographicProjection(centre: camera.centre).axes
        let viewport = GlobeViewport(width: size.width, height: size.height, globeRadius: globeRadius(in: size))
        let coast = scene.coastlines.visibleLines(camera: camera, viewport: viewport)
        let radius = viewport.globeRadius * camera.zoom
        let middle = CGPoint(x: size.width / 2, y: size.height / 2)

        /// The near-side parts of some lines, as one screen path.
        func path(_ lines: [[Vector3]]) -> Path {
            var path = Path()
            for line in lines {
                for piece in axes.visiblePieces(of: line) {
                    // The projection has y up; the screen has y down.
                    path.addLines(piece.map {
                        CGPoint(x: middle.x + $0.x * radius, y: middle.y - $0.y * radius)
                    })
                }
            }
            return path
        }

        let disc = CGRect(x: middle.x - radius, y: middle.y - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: disc), with: .color(Color(white: 0.92)))
        let coastColor = Color(white: 0.25)
        context.stroke(path(coast.filter { $0.opacity == 1 }.map(\.points)), with: .color(coastColor), lineWidth: 1)
        // One more pass for the islands fading in: those of one opacity are stroked together, and
        // the zoom steps are far enough apart that there are at most two opacities at a time.
        let fading = Dictionary(grouping: coast.filter { $0.opacity < 1 }, by: \.opacity)
        for (opacity, lines) in fading {
            context.stroke(path(lines.map(\.points)), with: .color(coastColor.opacity(opacity)), lineWidth: 1)
        }
        context.stroke(path(scene.rings.map { RangeRing.points(around: $0.centre, radiusKm: $0.radiusKm) }),
                       with: .color(.blue), lineWidth: 1.5)
        context.stroke(path(scene.arcs.map { GreatCircle.arc(from: $0.from, to: $0.to) }),
                       with: .color(.red), lineWidth: 2)

        return DrawnView(coastPoints: coast.reduce(0) { $0 + $1.points.count },
                         fadingPoints: fading.values.joined().reduce(0) { $0 + $1.points.count },
                         fadePasses: fading.count, camera: camera)
    }
}
