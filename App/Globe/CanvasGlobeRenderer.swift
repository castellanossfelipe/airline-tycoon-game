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
        private var halos: [String: GraphicsContext.ResolvedText] = [:]
        /// Each name's size, measured once per theme and passed to the layout (Software Design 4).
        private var sizes: [String: CGSize] = [:]

        func size(_ string: String, theme: GlobeTheme, in context: GraphicsContext, canvas: CGSize) -> CGSize {
            let resolved = text(string, theme: theme, in: context)
            if let size = sizes[string] { return size }
            let size = resolved.measure(in: canvas)
            sizes[string] = size
            return size
        }

        func text(_ string: String, theme: GlobeTheme,
                  in context: GraphicsContext) -> GraphicsContext.ResolvedText {
            clear(unless: theme)
            if let text = texts[string] { return text }
            let text = context.resolve(Text(string).font(.caption).foregroundStyle(theme.label))
            texts[string] = text
            return text
        }

        /// The same words in the halo's colour, drawn a little off in every direction under the name.
        func halo(_ string: String, theme: GlobeTheme, in context: GraphicsContext) -> GraphicsContext.ResolvedText {
            clear(unless: theme)
            if let text = halos[string] { return text }
            let text = context.resolve(Text(string).font(.caption).foregroundStyle(theme.nameHalo))
            halos[string] = text
            return text
        }

        func caption(_ string: String, theme: GlobeTheme,
                     in context: GraphicsContext) -> GraphicsContext.ResolvedText {
            clear(unless: theme)
            if let text = captions[string] { return text }
            let text = context.resolve(Text(string).font(.caption.bold()).foregroundStyle(theme.band))
            captions[string] = text
            return text
        }

        private func clear(unless theme: GlobeTheme) {
            guard self.theme != theme.name else { return }
            self.theme = theme.name
            texts = [:]
            captions = [:]
            halos = [:]
            sizes = [:]
        }
    }

    /// What the names remember from frame to frame: where each was placed, when it first appeared, and where
    /// the camera was, to tell how fast it moves (Systems Detail 16.2 item 3).
    private final class NameMemory {
        var spots: [String: LabelSpot] = [:]
        var appeared: [String: ContinuousClock.Instant] = [:]
        var lastCentre: Vector3?
        var lastTime: ContinuousClock.Instant?
        var speedPtPerSec = 0.0
        /// The camera only moves faster than this much between two frames to count as moving; see `speed`.
        let clock = ContinuousClock()

        /// Points per second the middle of the screen has moved since the last draw. A second draw of the same
        /// frame (no time passed) keeps the last figure.
        func speed(centre: Vector3, radiusPt: Double) -> Double {
            let now = clock.now
            defer { lastCentre = centre; lastTime = now }
            guard let lastCentre, let lastTime else { return 0 }
            let seconds = (now - lastTime) / .seconds(1)
            guard seconds > 1e-4 else { return speedPtPerSec }
            let dot = min(1, max(-1, lastCentre.x * centre.x + lastCentre.y * centre.y + lastCentre.z * centre.z))
            speedPtPerSec = acos(dot) * radiusPt / seconds
            return speedPtPerSec
        }
    }

    private let labelCache = LabelCache()
    /// Eight steps round a circle of the halo's width, in points.
    private static let haloOffsets: [(Double, Double)] = {
        let w = NameHalo.widthPt
        let d = w * 0.7071
        return [(w, 0), (-w, 0), (0, w), (0, -w), (d, d), (d, -d), (-d, d), (-d, -d)]
    }()
    private let memory = NameMemory()

    func globeRadius(in size: CGSize) -> Double {
        max(1, min(size.width, size.height) / 2 - 8)
    }

    func view(of scene: GlobeScene, camera: GlobeCamera, theme: GlobeTheme,
              recorder: FrameRecorder, reduceMotion: Bool) -> some View {
        Canvas { context, size in
            // Everything done per frame is inside the timing, so the HUD sees all of it.
            recorder.time {
                draw(scene, camera: camera, theme: theme, reduceMotion: reduceMotion, in: &context, size: size)
            }
        }
    }

    private func draw(_ scene: GlobeScene, camera: GlobeCamera, theme: GlobeTheme, reduceMotion: Bool,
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
        // Routes of the selected airport's focus are thicker and the rest dimmer (16.2); usually all alike.
        for (look, arcs) in Dictionary(grouping: scene.arcs, by: { [$0.opacity, $0.widthFactor] }) {
            context.stroke(path(arcs.map { GreatCircle.arc(from: $0.from, to: $0.to) }),
                           with: .color(theme.arc.opacity(look[0])), lineWidth: theme.arcWidth * look[1])
        }
        context.stroke(path([scene.pen, scene.settling]), with: .color(theme.coast.opacity(theme.penOpacity)),
                       lineWidth: theme.arcWidth)
        context.stroke(path(scene.broken), with: .color(theme.band), lineWidth: theme.arcWidth * 2)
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

        // Dots: only charted and just-beyond airports are given; the far side, the thinning of towns and the
        // size are GlobeDots' (16.2 item 1). A ring is open for a city just beyond.
        let selectedIDs = Set(scene.airports.filter(\.isSelected).map(\.id))
        let inputs = scene.dotInputs(axes: axes, onScreen: { onScreen($0) })
        let dots = GlobeDots.dots(from: inputs, zoom: camera.zoom, mode: scene.dotMode)
        // How each dot looks (Design Language 3.1): shape says what it is, light adds "for this plane, now".
        func colour(_ colour: DotLook.Colour) -> Color {
            switch colour {
            case .ink: theme.dotInk
            case .inkQuiet: theme.dotQuiet
            case .lightCore: theme.lightCore
            }
        }
        func shapePath(_ dot: DrawnDot, scale: Double = 1) -> Path {
            var shapes = Path()
            let radius = dot.radius * scale
            if dot.shape == .brokenRing {
                // An open ring with its notch at 12 o'clock (16.2): points by hand, clockwise on screen.
                let arc = BrokenRing.drawnArc
                for step in 0...24 {
                    let degrees = arc.startDeg + (arc.endDeg - arc.startDeg) * Double(step) / 24
                    let point = CGPoint(x: dot.point.x + radius * sin(degrees * .pi / 180),
                                        y: dot.point.y - radius * cos(degrees * .pi / 180))
                    if step == 0 { shapes.move(to: point) } else { shapes.addLine(to: point) }
                }
            } else {
                shapes.addEllipse(in: CGRect(x: dot.point.x - radius, y: dot.point.y - radius,
                                             width: radius * 2, height: radius * 2))
            }
            return shapes
        }
        /// One group of dots that look alike, drawn together in `target`.
        func draw(_ group: [DrawnDot], look: DotLook, into target: inout GraphicsContext) {
            var shapes = Path()
            var halos = Path()
            for dot in group {
                shapes.addPath(shapePath(dot))
                if look.haloStrength > 0 {
                    halos.addEllipse(in: CGRect(x: dot.point.x - dot.radius * 2.4, y: dot.point.y - dot.radius * 2.4,
                                                width: dot.radius * 4.8, height: dot.radius * 4.8))
                }
            }
            if look.haloStrength > 0 {
                target.fill(halos, with: .color(theme.lightHalo.opacity(0.55 * look.haloStrength)))
            }
            if let fill = look.fill, group.first?.shape == .solid {
                target.fill(shapes, with: .color(colour(fill)))
                // A lit dot keeps a fine ink rim, so it reads on yellow land.
                if look.stroke != fill { target.stroke(shapes, with: .color(colour(look.stroke)), lineWidth: 1) }
            } else {
                target.stroke(shapes, with: .color(colour(look.stroke)), lineWidth: 1.5)
            }
        }
        // A city being drawn in is drawn on its own, at its opacity; the rest, in groups that look alike.
        let fadingIDs = Set(scene.cityOpacity.filter { $0.value < 1 }.keys)
        for (id, opacity) in scene.cityOpacity where opacity < 1 {
            guard let dot = dots.first(where: { $0.id == id }), opacity > 0 else { continue }
            var faded = context
            faded.opacity = opacity
            draw([dot], look: DotLook.of(dot), into: &faded)
        }
        struct LookKey: Hashable { var fill: DotLook.Colour?; var stroke: DotLook.Colour; var halo: Double; var solid: Bool }
        var groups: [LookKey: (look: DotLook, dots: [DrawnDot])] = [:]
        for dot in dots where !selectedIDs.contains(dot.id) && !fadingIDs.contains(dot.id) {
            let look = DotLook.of(dot)
            let key = LookKey(fill: look.fill, stroke: look.stroke, halo: look.haloStrength, solid: dot.shape == .solid)
            groups[key, default: (look, [])].dots.append(dot)
        }
        // Halos first, so no halo covers a neighbour's dot; then quiet ink before full ink and light.
        for (_, group) in groups.sorted(by: { $0.key.halo < $1.key.halo }) where !group.dots.isEmpty {
            // Rings and broken rings of one look are stroked in one path.
            for ring in [true, false] {
                let part = group.dots.filter { ($0.shape == .solid) != ring }
                if !part.isEmpty { draw(part, look: group.look, into: &context) }
            }
        }
        // What the design on the workbench would chart: dim light, no name.
        spots(scene.previewLights, radius: GlobeDots.radius(atZoom: camera.zoom), color: theme.previewLight)
        // The selected airport keeps its big ring, as before.
        spots(scene.airports.filter(\.isSelected).map(\.position), radius: 8, color: theme.ring)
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

        // Names (16.2 items 2 and 3). Their sizes are measured once per theme. The layout is a pure function
        // that adds names only while the camera rests, and only removes them while it moves.
        var labelsDrawn = 0
        let candidates = scene.airports.filter { $0.nameKind != nil }
        let labelling = clock.measure {
            let speed = memory.speed(centre: camera.centre.unitVector, radiusPt: radius)
            let dotRadius = GlobeDots.radius(atZoom: camera.zoom)
            var names: [LabelCandidate] = []
            var texts: [String: String] = [:]
            for airport in candidates {
                guard let kind = airport.nameKind else { continue }
                let projected = axes.project(airport.position)
                let point = onScreen(projected)
                let words = airport.label
                let measured = labelCache.size(words, theme: theme, in: context, canvas: size)
                texts[airport.id] = words
                names.append(LabelCandidate(
                    id: airport.id, kind: kind, sortKey: airport.sortKey, point: ScreenPoint(x: point.x, y: point.y),
                    depth: projected.depth, width: measured.width, height: measured.height,
                    dotRadius: airport.isSelected ? 8 : dotRadius))
            }
            let placed = LabelLayout.place(
                candidates: names, zoom: camera.zoom,
                screen: ScreenRect(x: 0, y: 0, width: size.width, height: size.height), keepOut: scene.keepOut,
                previous: memory.spots, cameraSpeedPtPerSec: speed)
            let now = memory.clock.now
            memory.spots = Dictionary(uniqueKeysWithValues: placed.map { ($0.id, $0.spot) })
            memory.appeared = memory.appeared.filter { memory.spots[$0.key] != nil }
            for name in placed {
                if memory.appeared[name.id] == nil { memory.appeared[name.id] = now }
                let age = (now - (memory.appeared[name.id] ?? now)) / .seconds(1)
                var faded = context
                faded.opacity = NameFade.opacity(ageSeconds: age, reduceMotion: reduceMotion) * (scene.cityOpacity[name.id] ?? 1)
                let middle = CGPoint(x: name.rect.x + name.rect.width / 2, y: name.rect.y + name.rect.height / 2)
                // A thin neutral halo under the name (16.2 item 2): the words in paper, a little off every way.
                let halo = labelCache.halo(texts[name.id] ?? "", theme: theme, in: context)
                for (dx, dy) in Self.haloOffsets {
                    faded.draw(halo, at: CGPoint(x: middle.x + dx, y: middle.y + dy))
                }
                faded.draw(labelCache.text(texts[name.id] ?? "", theme: theme, in: context), at: middle)
                labelsDrawn += 1
            }
        }

        return DrawnView(coastPoints: coast.reduce(0) { $0 + $1.points.count },
                         fadingPoints: fading.values.joined().reduce(0) { $0 + $1.points.count },
                         fadePasses: fading.count, camera: camera,
                         chooseMs: choosing / .milliseconds(1), labelMs: labelling / .milliseconds(1),
                         labelsDrawn: labelsDrawn, labelPlaces: candidates.count)
    }
}

extension GlobeScene {
    /// The airports as dot inputs, in screen points for the camera whose axes these are.
    func dotInputs(axes: OrthographicAxes, onScreen: (ProjectedPoint) -> CGPoint) -> [DotInput] {
        airports.map { airport in
            let projected = axes.project(airport.position)
            let point = onScreen(projected)
            return DotInput(id: airport.id, point: ScreenPoint(x: point.x, y: point.y), depth: projected.depth,
                            isTown: airport.isTown, population: airport.population, state: airport.state,
                            isYours: airport.isYours, inReach: airport.inReach, isSelected: airport.isSelected,
                            isJustBeyondForPlane: airport.isJustBeyondForPlane, isBandOnly: airport.isBandOnly,
                            isOnSelectedRoute: airport.isOnSelectedRoute)
        }
    }
}

extension GlobeScene {
    /// The same, for the view `viewport` shows of `camera`: how a tap finds out which airports are drawn.
    func dotInputs(camera: GlobeCamera, viewport: GlobeViewport) -> [DotInput] {
        let radius = viewport.globeRadius * camera.zoom
        return dotInputs(axes: OrthographicProjection(centre: camera.centre).axes) {
            CGPoint(x: viewport.width / 2 + $0.x * radius, y: viewport.height / 2 - $0.y * radius)
        }
    }
}
