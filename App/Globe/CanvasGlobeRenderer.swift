import JBGeo
import JBWorld
import SwiftUI

/// The globe as a flat disc drawn with SwiftUI `Canvas`.
struct CanvasGlobeRenderer: GlobeRenderer {
    /// Each label's text, resolved the first time it is drawn and used again (Software Design 8).
    private final class LabelCache {
        private var theme: String?
        private var texts: [String: GraphicsContext.ResolvedText] = [:]

        private var captions: [String: GraphicsContext.ResolvedText] = [:]

        func text(_ string: String, theme: GlobeTheme,
                  in context: GraphicsContext) -> GraphicsContext.ResolvedText {
            clear(unless: theme)
            if let text = texts[string] { return text }
            let text = context.resolve(Text(string).font(.caption).foregroundStyle(theme.label))
            texts[string] = text
            return text
        }

        func caption(_ string: String, theme: GlobeTheme,
                     in context: GraphicsContext) -> GraphicsContext.ResolvedText {
            clear(unless: theme)
            if let text = captions[string] { return text }
            let text = context.resolve(Text(string).font(.caption.bold()).foregroundStyle(theme.arc))
            captions[string] = text
            return text
        }

        private func clear(unless theme: GlobeTheme) {
            guard self.theme != theme.name else { return }
            self.theme = theme.name
            texts = [:]
            captions = [:]
        }
    }

    private let labelCache = LabelCache()

    func globeRadius(in size: CGSize) -> Double {
        max(1, min(size.width, size.height) / 2 - 8)
    }

    func view(of scene: GlobeScene, camera: GlobeCamera, theme: GlobeTheme,
              recorder: FrameRecorder) -> some View {
        Canvas { context, size in
            // Everything done per frame is inside the timing, so the HUD sees all of it.
            recorder.time {
                draw(scene, camera: camera, theme: theme, in: &context, size: size)
            }
        }
    }

    private func draw(_ scene: GlobeScene, camera: GlobeCamera, theme: GlobeTheme,
                      in context: inout GraphicsContext, size: CGSize) -> DrawnView {
        let clock = ContinuousClock()
        // Worked out once for the frame, and used for every line.
        let axes = OrthographicProjection(centre: camera.centre).axes
        let viewport = GlobeViewport(width: size.width, height: size.height, globeRadius: globeRadius(in: size))
        var coast: [CoastlineLine] = []
        // Timed apart from the stroking, to see whether culling needs a coarse grid.
        let choosing = clock.measure {
            coast = scene.coastlines.visibleLines(camera: camera, viewport: viewport)
        }
        let radius = viewport.globeRadius * camera.zoom
        let middle = CGPoint(x: size.width / 2, y: size.height / 2)
        /// The projection has y up; the screen has y down.
        func onScreen(_ point: ProjectedPoint) -> CGPoint {
            CGPoint(x: middle.x + point.x * radius, y: middle.y - point.y * radius)
        }

        /// The near-side parts of some lines, as one screen path.
        func path(_ lines: [[Vector3]]) -> Path {
            var path = Path()
            for line in lines {
                for piece in axes.visiblePieces(of: line) {
                    path.addLines(piece.map(onScreen))
                }
            }
            return path
        }

        let disc = CGRect(x: middle.x - radius, y: middle.y - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: disc), with: .color(theme.disc))
        context.stroke(path(coast.filter { $0.opacity == 1 }.map(\.points)), with: .color(theme.coast),
                       lineWidth: theme.coastWidth)
        // One more pass for the islands fading in: those of one opacity are stroked together, and
        // the zoom steps are far enough apart that there are at most two opacities at a time.
        let fading = Dictionary(grouping: coast.filter { $0.opacity < 1 }, by: \.opacity)
        for (opacity, lines) in fading {
            context.stroke(path(lines.map(\.points)), with: .color(theme.coast.opacity(opacity)),
                           lineWidth: theme.coastWidth)
        }
        context.stroke(path(scene.rings.map { RangeRing.points(around: $0.centre, radiusKm: $0.radiusKm) }),
                       with: .color(theme.ring), lineWidth: theme.ringWidth)
        context.stroke(path(scene.shapedRings), with: .color(theme.ring), lineWidth: theme.ringWidth)
        context.stroke(path(scene.arcs.map { GreatCircle.arc(from: $0.from, to: $0.to) }),
                       with: .color(theme.arc), lineWidth: theme.arcWidth)
        context.stroke(path([scene.pen, scene.settling]), with: .color(theme.coast.opacity(theme.penOpacity)),
                       lineWidth: theme.arcWidth)
        context.stroke(path(scene.broken), with: .color(theme.arc), lineWidth: theme.arcWidth * 2)
        context.stroke(path([scene.settling]), with: .color(theme.arc.opacity(scene.inked)),
                       lineWidth: theme.arcWidth)

        /// A filled circle at each of those places that is on the near side.
        func spots(_ places: [Vector3], radius: CGFloat, color: Color) {
            var path = Path()
            for place in places {
                let projected = axes.project(place)
                guard projected.depth >= 0 else { continue }
                let point = onScreen(projected)
                path.addEllipse(in: CGRect(x: point.x - radius, y: point.y - radius,
                                           width: radius * 2, height: radius * 2))
            }
            context.fill(path, with: .color(color))
        }

        func dots(_ kind: GlobeScene.Dot.Kind) -> [Vector3] {
            scene.dots.filter { $0.kind == kind }.map(\.position)
        }
        spots(dots(.other), radius: 2.5, color: theme.coast)
        spots(dots(.yours), radius: 4, color: theme.arc)
        spots(dots(.selected), radius: 8, color: theme.ring)
        spots(scene.planes, radius: 6, color: theme.plane)

        /// A ring on the ground round a place, that many points in radius at the middle of the screen,
        /// so that it foreshortens and goes behind the globe with the land.
        func groundRing(round place: Vector3, screenPt: Double, color: Color) {
            let radiusKm = RangeRing.radiusKm(screenPt: screenPt, zoom: camera.zoom, viewport: viewport)
            context.stroke(path([RangeRing.points(around: LatLon(place), radiusKm: radiusKm)]),
                           with: .color(color), lineWidth: theme.ringWidth)
        }
        if let handle = scene.handle {
            // The size of the touch target: what is ringed in the middle of the screen can be pressed.
            groundRing(round: handle, screenPt: RouteDrawing<AirportID>.thumbStartRadiusPt,
                       color: theme.ring.opacity(theme.handleOpacity))
        }
        if let endBar = scene.endBar {
            let handles = RouteDrawing<AirportID>.handles(of: endBar.places, camera: camera, viewport: viewport,
                                                          card: endBar.card, maxStops: endBar.maxStops)
            // Attached to the line: a stub from the tip to the bar's spot, with a crossbar at its end, in the
            // pen's light.
            if let spot = handles.endBar, let direction = handles.endBarDirection, let tip = handles.stops.last ?? nil {
                var bar = Path()
                bar.move(to: CGPoint(x: tip.x, y: tip.y))
                bar.addLine(to: CGPoint(x: spot.x, y: spot.y))
                bar.move(to: CGPoint(x: spot.x - direction.y * 11, y: spot.y + direction.x * 11))
                bar.addLine(to: CGPoint(x: spot.x + direction.y * 11, y: spot.y - direction.x * 11))
                context.stroke(bar, with: .color(theme.coast.opacity(theme.penOpacity)),
                               style: StrokeStyle(lineWidth: theme.arcWidth * 2, lineCap: .round))
            }
        }
        for stop in scene.pinned {
            groundRing(round: stop, screenPt: 12, color: theme.ring)
        }
        spots(scene.pinned, radius: 9, color: theme.ring.opacity(0.35))
        if let snap = scene.snap {
            groundRing(round: snap, screenPt: 12, color: theme.ring)
        }

        for caption in scene.captions {
            let projected = axes.project(caption.position)
            guard projected.depth > 0 else { continue }
            let point = onScreen(projected)
            let words = labelCache.caption(caption.text, theme: theme, in: context)
            let measured = words.measure(in: size)
            let backing = CGRect(x: point.x - measured.width / 2 - 6, y: point.y - measured.height / 2 - 3,
                                 width: measured.width + 12, height: measured.height + 6)
            context.fill(Path(roundedRect: backing, cornerRadius: backing.height / 2),
                         with: .color(.white.opacity(0.95)))
            context.draw(words, at: point)
        }

        // Labels: those on the near side and on the screen. No collision layout; that is S1.6.
        var labelsDrawn = 0
        let labelling = clock.measure {
            let screen = CGRect(origin: .zero, size: size)
            for label in scene.labels {
                let projected = axes.project(label.position)
                guard projected.depth > 0 else { continue }
                let point = onScreen(projected)
                guard screen.contains(point) else { continue }
                context.draw(labelCache.text(label.text, theme: theme, in: context), at: point)
                labelsDrawn += 1
            }
        }

        return DrawnView(coastPoints: coast.reduce(0) { $0 + $1.points.count },
                         fadingPoints: fading.values.joined().reduce(0) { $0 + $1.points.count },
                         fadePasses: fading.count, camera: camera,
                         chooseMs: choosing / .milliseconds(1), labelMs: labelling / .milliseconds(1),
                         labelsDrawn: labelsDrawn, labelPlaces: scene.labels.count)
    }
}
