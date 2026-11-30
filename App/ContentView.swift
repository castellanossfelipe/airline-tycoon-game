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

    var body: some View {
        GeometryReader { screen in
            let cardHeight = screen.size.height * workshopShare
            GlobeView(scene: scene, theme: .greyBox, motion: motion, recorder: recorder) { touch, viewport in
                let picked = GlobePick.pick(at: touch, among: candidates, camera: motion.camera, viewport: viewport)
                // In the workshop a tap only moves the ring: it never opens a route.
                if workshop != nil { workshop?.tap(picked) } else { store.tap(picked) }
            }
            .padding(.bottom, workshop == nil ? 0 : cardHeight)
            .overlay(alignment: .bottom) {
                if let current = workshop {
                    // Not `Binding($workshop)`, which traps if it is read after Close.
                    let open = Binding(get: { workshop ?? current },
                                       set: { if workshop != nil { workshop = $0 } })
                    WorkshopCard(store: store, workshop: open) { workshop = nil }
                        .frame(height: cardHeight)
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

    private var candidates: [PickCandidate<AirportID>] {
        store.airports.map {
            PickCandidate(id: $0.id, place: $0.place, weight: store.state?.pickWeight(of: $0.id) ?? 1)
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
            scene.arcs += zip(places, places.dropFirst()).map { GlobeScene.Arc(from: $0, to: $1) }
            if let state = store.state, let cruise = state.cruiseKmh(of: route, in: store.world),
               let place = Engine.planePosition(on: route, at: state.simTime, cruiseKmh: cruise,
                                                world: store.world) {
                scene.planes.append(place.unitVector)
            }
        }
        if let workshop, let centre = workshop.airport.flatMap(store.world.airport)?.place {
            scene.shapedRings = [RangeRing.points(around: centre, distancesKm: workshop.ringKm)]
        }
        return scene
    }
}

/// Cash, and what a tap will do next.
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
            // A route cannot be removed yet, so say what the next tap does before it does it.
            let plane = state.idlePlanes.isEmpty ? "no plane is free, so none will fly it" : "your plane will fly it"
            return "From \(airport.city): a second airport opens a route; \(plane)"
        }
        if state.routes.isEmpty { return "Tap two airports to open a route" }
        let flying = state.routes.values.filter { !$0.planes.isEmpty }.count
        return "\(state.routes.count) route\(state.routes.count == 1 ? "" : "s"), \(flying) flown"
    }
}

#Preview {
    ContentView(store: GameStore(airports: Airports.bundled, planes: Planes.bundled))
}
