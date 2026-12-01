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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Worked out when the line, the plane or the routes change, and not every frame.
    @State private var penStretches: [BandStretch] = []
    @State private var routeCard: RouteCard?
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
                      onPlan: { store.plan($0) })
            .padding(.bottom, workshop == nil ? 0 : cardHeight)
            .overlay(alignment: .bottom) {
                if let current = workshop {
                    // Not `Binding($workshop)`, which traps if it is read after Close.
                    let open = Binding(get: { workshop ?? current },
                                       set: { if workshop != nil { workshop = $0 } })
                    WorkshopCard(store: store, workshop: open) { workshop = nil }
                        .frame(height: cardHeight)
                } else if let card = routeCard, store.planning.destination != nil, motion.drawing == nil {
                    RouteCardView(card: card, open: openRoute, changePlane: store.changePlane,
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
        var from: AirportID?
        var to: AirportID?
        var plane: PlaneID?
        var routes: Int
        var idle: Int
    }

    private var penKey: PenKey {
        PenKey(from: store.selected, to: target,
               plane: store.state.flatMap { store.planning.plane(in: $0) },
               routes: store.state?.routes.count ?? 0, idle: store.state?.idlePlanes.count ?? 0)
    }

    /// Where the line ends: the snap while drawing, or else the route card's destination.
    private var target: AirportID? {
        if let drawing = motion.drawing { drawing.snap } else { store.planning.destination }
    }

    private func updatePen() {
        penStretches = []
        routeCard = nil
        guard let state = store.state, let from = store.selected, let to = target,
              let plane = store.planning.plane(in: state),
              let command = store.planning.command(to: to, in: state)
        else { return }
        if case let .route(route) = Engine.preview(command, on: state, world: store.world) {
            penStretches = route.legs.first?.bandStretches ?? []
        }
        routeCard = RouteCard(from: from, to: to, plane: plane, in: state, world: store.world)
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
        return DrawRequest(selected: selected, candidates: candidates)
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
        // While a drag could start a line: no route card up and none being drawn.
        if motion.drawing == nil, store.planning.destination == nil,
           let airport = drawRequest()?.selected, let place = store.world.airport(airport)?.place {
            scene.handle = place.unitVector
        }
        let to = target.flatMap(store.world.airport)?.place
        if let end = to ?? motion.penPlace {
            scene.pen = GreatCircle.arc(from: from, to: end)
        }
        if let to {
            scene.snap = to.unitVector
            scene.broken = penStretches.map {
                GreatCircle.part(from: from, to: to, fromKm: $0.fromKm, toKm: $0.toKm)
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
