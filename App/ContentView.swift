import JBGeo
import JBRules
import JBSim
import JBWorld
import OSLog
import SwiftUI

/// The globe with one card over it.
struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    let store: GameStore
    @State private var motion = GlobeMotion(camera: GlobeCamera(centre: LatLon(latDeg: 40, lonDeg: -40)))
    @State private var recorder = FrameRecorder()
    private let coastlines = Coastlines.bundled
    /// Nil while the workshop is shut.
    @State private var workshop: Workshop?
    /// How much of the screen the workshop takes; the globe has the rest. [tune]
    private let workshopShare = 0.62
    /// The most of the screen the route card takes before it scrolls. [tune]
    private let cardShare = 0.72
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Worked out when the line, the plane or the routes change, and not every frame.
    /// The band's broken stretches, for each leg of the line.
    @State private var penStretches: [[BandStretch]] = []
    @State private var planCard: PlanCard?
    @State private var penCaption: PenCaption?
    /// The airports the last line could have meant: the one it snapped, then those also there.
    @State private var meant: [AirportID] = []
    @State private var planningRingKm: [Double] = []

    var body: some View {
        GeometryReader { screen in
            let cardHeight = screen.size.height * workshopShare
            GlobeView(scene: scene, theme: .greyBox, motion: motion, recorder: recorder,
                      onTap: { touch, viewport in
                          let picked = GlobePick.pick(at: touch, among: candidates, camera: motion.camera,
                                                      viewport: viewport)
                          // In the workshop a tap only moves the ring.
                          if workshop != nil { workshop?.tap(picked) } else { store.tap(picked) }
                      },
                      drawRequest: drawRequest,
                      onPlan: { lifted in
                          meant = [lifted.plan.to] + lifted.alsoHere
                          store.plan(lifted.plan)
                      },
                      fingerChip: fingerChip,
                      topInset: screen.safeAreaInsets.top)
            .padding(.bottom, workshop == nil ? 0 : cardHeight)
            .overlay(alignment: .bottom) {
                if let current = workshop {
                    // Not `Binding($workshop)`, which traps if it is read after Close.
                    let open = Binding(get: { workshop ?? current },
                                       set: { if workshop != nil { workshop = $0 } })
                    WorkshopCard(store: store, workshop: open) { workshop = nil }
                        .frame(height: cardHeight)
                } else if let card = shownCard {
                    RouteCardView(card: card, alsoHere: alsoHere, maxHeight: screen.size.height * cardShare,
                                  penRed: GlobeTheme.greyBox.arc, choose: reaim, open: openRoute,
                                  openWorkshop: openWorkshop, changePlane: store.changePlane,
                                  dismiss: store.dismissRouteCard)
                } else {
                    GameCard(store: store, openWorkshop: openWorkshop)
                }
            }
        }
        // Works the ring out again only if the design or the airport has changed.
        .onChange(of: workshop) { updateRing() }
        .onChange(of: workshop?.airport) { showRingAirport() }
        .onChange(of: workshop?.spec.type) { showRingAirport() }
        .sensoryFeedback(.selection, trigger: store.selected) { _, new in new != nil }
        .sensoryFeedback(.success, trigger: store.routesOpened)
        // The pen taking hold; a drag that turns the globe gives none.
        .sensoryFeedback(.impact(weight: .medium), trigger: motion.drawing != nil) { _, drawing in drawing }
        // Each change of snap while a line is being drawn.
        .sensoryFeedback(.impact(flexibility: .soft), trigger: motion.drawing?.snap) { _, _ in
            motion.drawing != nil
        }
        // A stop pinned by a pause, and one the limit refuses.
        .sensoryFeedback(.impact(flexibility: .soft), trigger: motion.pinCount) { _, new in new > 0 }
        .sensoryFeedback(.warning, trigger: motion.refusalCount) { _, new in new > 0 }
        // A card that says no, as it comes up.
        .sensoryFeedback(.warning, trigger: failingCard) { _, new in new != nil }
        .onChange(of: penKey, initial: true) { updatePen() }
        .onChange(of: ringKey, initial: true) { updatePlanningRing() }
        // While the app is in front, once a second.
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            store.activate()
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                store.catchUp()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { store.enterBackground() }
        }
        .task {
            let count = store.airports.count
            let log = Logger(subsystem: "JustBeyond", category: "World")
            log.notice("Loaded \(count) airports")
            // Nothing reads the ocean map or the wind yet; loading them here shows the app carries them.
            if Oceans.bundled != nil { log.notice("Loaded oceans") }
            if Winds.bundled != nil { log.notice("Loaded wind") }
            let types = store.world.planes.types.count
            log.notice("Loaded \(types) plane types")
        }
    }

    private func openWorkshop() {
        guard let state = store.state else { return }
        let airport = Workshop.openingAirport(selected: store.selected, state: state)
        store.clearSelection()
        workshop = Workshop(airport: airport)
        updateRing()
        showRingAirport()
    }

    private func updateRing() {
        if let wind = Winds.bundled { workshop?.updateRing(in: store.world, wind: wind) }
    }

    private func showRingAirport() {
        guard let workshop, let place = workshop.airport.flatMap(store.world.airport)?.place else { return }
        motion.show(GlobeCamera(centre: place, zoom: workshop.ringZoom(in: store.world)))
    }

    /// What the pen's red stretches and the route card depend on.
    private struct PenKey: Equatable {
        var stops: [AirportID]
        var plane: PlaneID?
        var routes: Int
        var idle: Int
    }

    private var penKey: PenKey {
        PenKey(stops: lineStops,
               plane: store.state.flatMap { store.planning.plane(in: $0) },
               routes: store.state?.routes.count ?? 0, idle: store.state?.idlePlanes.count ?? 0)
    }

    /// The stops of the line shown: the one being drawn, with the snap as its last, or else the card's.
    private var lineStops: [AirportID] {
        if let drawing = motion.drawing { drawing.lift()?.stops ?? [] } else { store.planning.stops }
    }

    /// What floats above the finger: the card's verdict on the snap, or why a stop is refused.
    private var fingerChip: String? {
        guard let drawing = motion.drawing else { return nil }
        if drawing.refused != nil { return PlanCard.limitChip(maxStops: drawing.maxStops) }
        return drawing.snap == nil ? nil : planCard?.chip
    }

    /// The route card on screen: none while a line is being drawn.
    private var shownCard: PlanCard? {
        store.planning.destination != nil && motion.drawing == nil ? planCard : nil
    }

    private var failingCard: String? {
        shownCard.flatMap { $0.verdict == .fails ? $0.title : nil }
    }

    private var alsoHere: [RouteCardView.Other] {
        guard let current = store.planning.destination, meant.contains(current) else { return [] }
        return meant.filter { $0 != current }.compactMap { id in
            store.world.airport(id).map { RouteCardView.Other(id: id, city: $0.city) }
        }
    }

    /// An "Also here" chip: the same line to another airport.
    private func reaim(_ to: AirportID) {
        guard let from = store.selected else { return }
        store.plan(RouteDrawing.Plan(from: from, to: to, via: store.planning.via))
    }

    private func updatePen() {
        penStretches = []
        planCard = nil
        penCaption = nil
        let stops = lineStops
        guard let state = store.state, stops.count >= 2, let from = stops.first, let to = stops.last,
              let plane = store.planning.plane(in: state)
        else { return }
        let command = Command.createRoute(stops: stops, planes: [plane])
        if case let .route(route) = Engine.preview(command, on: state, world: store.world,
                                                   maxStops: store.maxStops) {
            penStretches = route.legs.map(\.bandStretches)
            // The caption is for a line of two stops; a longer one waits for S1.6.
            if stops.count == 2 {
                penCaption = PenCaption.band(from: from, to: to, preview: route, world: store.world)
            }
        }
        planCard = PlanCard(stops: stops, plane: plane, in: state, world: store.world, maxStops: store.maxStops)
    }

    /// The ring shows while a line is being drawn and while its card is up.
    private struct RingKey: Equatable {
        var from: AirportID?
        var plane: PlaneID?
    }

    private var ringKey: RingKey {
        guard motion.drawing != nil || store.planning.destination != nil else { return RingKey() }
        return RingKey(from: store.selected, plane: store.state.flatMap { store.planning.plane(in: $0) })
    }

    private func updatePlanningRing() {
        guard ringKey.from != nil, let state = store.state else {
            planningRingKm = []
            return
        }
        planningRingKm = store.planning.ringKm(in: state, world: store.world)
    }

    private func drawRequest() -> DrawRequest? {
        guard let state = store.state,
              let selected = store.planning.drawableAirport(in: state, workshopUp: workshop != nil)
        else { return nil }
        return DrawRequest(selected: selected, candidates: candidates, tip: store.planning.destination,
                           via: store.planning.via, maxStops: store.maxStops)
    }

    private func openRoute() {
        guard let from = store.selected, let to = store.planning.destination, store.openRoute() else { return }
        if !reduceMotion { motion.settle(from: from, to: to) }
    }

    private var candidates: [PickCandidate<AirportID>] {
        store.airports.map {
            PickCandidate(id: $0.id, place: $0.place, weight: store.state?.pickWeight(of: $0.id) ?? 1)
        }
    }

    /// The pen, its red stretches, the snap ring and the planning plane's range.
    private func addPlanning(to scene: inout GlobeScene) {
        guard workshop == nil, let from = store.selected.flatMap(store.world.airport)?.place else { return }
        if !planningRingKm.isEmpty {
            scene.shapedRings.append(RangeRing.points(around: from, distancesKm: planningRingKm))
        }
        // While a drag could start a line, ring where to press: the end of the card's line, or with
        // no card up the selected airport.
        if motion.drawing == nil, let request = drawRequest(),
           let place = store.world.airport(request.tip ?? request.selected)?.place {
            scene.handle = place.unitVector
        }
        let places = lineStops.compactMap { store.world.airport($0)?.place }
        // The pen goes through every stop, and on to the finger while it holds no snap.
        var pen: [Vector3] = []
        for (a, b) in zip(places, places.dropFirst()) { pen += GreatCircle.arc(from: a, to: b) }
        if let drawing = motion.drawing, drawing.snap == nil, let end = motion.penPlace {
            pen += GreatCircle.arc(from: places.last ?? from, to: end)
        }
        scene.pen = pen
        // The stops pinned while drawing, or those of the card's line, are ringed full.
        let stops = motion.drawing?.pinned ?? Array(store.planning.via)
        scene.pinned = stops.compactMap { store.world.airport($0)?.place.unitVector }
        if places.count >= 2, let to = places.last {
            // Only while drawing: with the card up, the ring to grab is the one at the end.
            if motion.drawing != nil { scene.snap = to.unitVector }
            scene.broken = zip(zip(places, places.dropFirst()), penStretches).flatMap { ends, stretches in
                stretches.map { GreatCircle.part(from: ends.0, to: ends.1, fromKm: $0.fromKm, toKm: $0.toKm) }
            }
            if let caption = penCaption {
                let place = LatLon(latDeg: caption.lat, lonDeg: caption.lon)
                scene.captions = [GlobeScene.Label(text: caption.text, position: place.unitVector)]
            }
        }
    }

    /// What the state looks like on the globe.
    private var scene: GlobeScene {
        var scene = GlobeScene(coastlines: coastlines)
        let routes = (store.state?.routes.values.map { $0 } ?? []).sorted { $0.id < $1.id }
        let yours = Set(routes.flatMap(\.stops))
        scene.dots = store.airports.map { airport in
            let kind: GlobeScene.Dot.Kind = airport.id == (workshop?.airport ?? store.selected) ? .selected
                : yours.contains(airport.id) ? .yours : .other
            return GlobeScene.Dot(position: airport.place.unitVector, kind: kind)
        }
        for route in routes {
            let places = route.stops.compactMap { store.world.airport($0)?.place }
            if let ink = motion.settling, route.stops == [ink.from, ink.to], places.count == 2 {
                scene.settling = GreatCircle.arc(from: places[0], to: places[1])
                scene.inked = ink.progress
            } else {
                scene.arcs += zip(places, places.dropFirst()).map { GlobeScene.Arc(from: $0, to: $1) }
            }
            if let state = store.state, let cruise = state.cruiseKmh(of: route, in: store.world),
               let place = Engine.planePosition(on: route, at: state.simTime, cruiseKmh: cruise,
                                                world: store.world) {
                scene.planes.append(place.unitVector)
            }
        }
        if let workshop, let centre = workshop.airport.flatMap(store.world.airport)?.place {
            scene.shapedRings = [RangeRing.points(around: centre, distancesKm: workshop.ringKm)]
        }
        addPlanning(to: &scene)
        return scene
    }
}

/// Cash, and what can be done next.
private struct GameCard: View {
    let store: GameStore
    let openWorkshop: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            if let problem = store.loadProblem {
                Text(problem)
                Text("It has been left untouched.")
            } else if let state = store.state {
                Text(state.cash.dollars, format: .currency(code: "USD").precision(.fractionLength(0)))
                    .font(.title2.monospacedDigit().bold())
                Text(hint(for: state))
                    .font(.footnote)
                Button("Workshop", action: openWorkshop)
                    .buttonStyle(.bordered)
                    .tint(Color(white: 0.2))
                if let problem = store.saveProblem {
                    Text(problem).font(.footnote).foregroundStyle(.red)
                }
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.black)
        .padding(12)
        .frame(maxWidth: 360)
        .background(.white.opacity(0.9), in: .rect(cornerRadius: 12))
        .padding([.horizontal, .bottom], 16)
    }

    private func hint(for state: GameState) -> String {
        if let selected = store.selected, let airport = store.world.airport(selected) {
            return store.planning.message(in: state)
                ?? "From \(airport.city): drag from it to another airport to plan a route"
        }
        if state.routes.isEmpty { return "Tap an airport, then drag from it to plan a route" }
        let flying = state.routes.values.filter { !$0.planes.isEmpty }.count
        return "\(state.routes.count) route\(state.routes.count == 1 ? "" : "s"), \(flying) flown"
    }
}

#Preview {
    ContentView(store: GameStore(airports: Airports.bundled, planes: Planes.bundled,
                                 wind: Winds.bundled ?? .calm))
}
