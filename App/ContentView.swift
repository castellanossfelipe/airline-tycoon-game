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
    /// What floats above the finger while a handle is dragged: the city it holds and the worst touching leg.
    @State private var snapChip: String?
    /// Why the last tap changed nothing: a line holds so many stops.
    @State private var limitNote: String?
    @State private var planningRingKm: [Double] = []
    /// Where the route card is on the screen, for the end bar to keep clear of (zero while none is up).
    @State private var cardFrame: CGRect = .zero
    /// Lifts that changed the line, so that each one can be felt.
    @State private var lineChanges = 0
    /// Which airports are just beyond across the whole map (browsing), and for this plane from the selected
    /// airport (planning). Worked out when what they depend on changes, never in a redraw (Systems Detail 4.5).
    @State private var mapBeyond: [AirportID: Gap] = [:]
    @State private var planningReach: PlanningReach?
    /// The airports the last tap could have meant, best first: the pick, then the "Also here" chips (16.3).
    @State private var tapRanking: [AirportID] = []
    /// Where the airport card is, so names keep clear of it.
    @State private var gameCardFrame: CGRect = .zero
    /// The cities the workshop's design would chart, shown as dim light.
    @State private var previewCities: [AirportID] = []
    private static let screenSpace = "screen"

    var body: some View {
        GeometryReader { screen in
            let cardHeight = screen.size.height * workshopShare
            GlobeView(scene: scene, theme: .era3, motion: motion, recorder: recorder, reveal: chartingReveal,
                      onTap: { touch, viewport in
                          // One ranking gives the pick and the chips, among the airports that are drawn.
                          let drawn = Set(GlobeDots.pickable(
                              from: scene.dotInputs(camera: motion.camera, viewport: viewport)))
                          let ranking = GlobePick.ranked(at: touch, among: candidates.filter { drawn.contains($0.id.code) },
                                                         camera: motion.camera, viewport: viewport)
                          let picked = ranking.first
                          // In the workshop a tap only moves the ring.
                          if workshop != nil {
                              workshop?.tap(picked)
                              tapRanking = []
                          } else {
                              let others = Array(ranking.dropFirst().prefix(GlobePick.alsoHereLimit))
                              limitNote = nil
                              switch store.tap(picked, alsoHere: others) {
                              case .lineChanged: lineChanges += 1
                              case let .refused(maxStops): limitNote = PlanCard.limitChip(maxStops: maxStops)
                              case .selected, .unchanged: break
                              }
                              tapRanking = Array(ranking.prefix(1 + GlobePick.alsoHereLimit))
                          }
                      },
                      onDoubleTap: {
                          // A double-tap zooms; the line goes back to before its first tap (16.3 item 6).
                          store.doubleTapped()
                          limitNote = nil
                      },
                      drawRequest: drawRequest,
                      onPlan: { lifted in
                          // A spring back, a refused stop or a stray touch leaves the line as it was.
                          guard lifted.changed else { return }
                          lineChanges += 1
                          limitNote = nil
                          store.plan(lifted.plan, alsoHere: lifted.alsoHere)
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
                    RouteCardView(card: card, alsoHere: alsoHere, note: limitNote,
                                  canUndo: store.planning.canUndo, maxHeight: screen.size.height * cardShare,
                                  penRed: GlobeTheme.era3.band, choose: store.swapEnd, open: openRoute,
                                  openWorkshop: openWorkshop, changePlane: store.changePlane,
                                  undo: { limitNote = nil; store.undo() },
                                  dismiss: store.dismissRouteCard)
                        .background {
                            GeometryReader { card in
                                Color.clear.preference(key: CardFrameKey.self,
                                                       value: card.frame(in: .named(Self.screenSpace)))
                            }
                        }
                } else {
                    GameCard(store: store, alsoHere: gameCardChips, choose: store.select, openWorkshop: openWorkshop)
                        .background {
                            GeometryReader { card in
                                Color.clear.preference(key: GameCardFrameKey.self,
                                                       value: card.frame(in: .named(Self.screenSpace)))
                            }
                        }
                }
            }
            .coordinateSpace(name: Self.screenSpace)
            .onPreferenceChange(CardFrameKey.self) { cardFrame = $0 }
            .onPreferenceChange(GameCardFrameKey.self) { gameCardFrame = $0 }
        }
        // Works the ring out again only if the design or the airport has changed.
        .onChange(of: workshop) { updateRing() }
        // Once saved, a design charts what it showed as dim light, so the light goes.
        .onChange(of: store.revealBatches) { updateRing() }
        .onChange(of: workshop?.airport) { showRingAirport() }
        .onChange(of: workshop?.spec.type) { showRingAirport() }
        .sensoryFeedback(.selection, trigger: store.selected) { _, new in new != nil }
        .sensoryFeedback(.success, trigger: store.routesOpened)
        // One light tick for a batch of newly charted cities, not one each (16.7 item 9).
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: store.revealBatches)
        // The pen taking hold; a drag that turns the globe gives none.
        .sensoryFeedback(.impact(weight: .medium), trigger: motion.drawing != nil) { _, drawing in drawing }
        // Each change of snap while a line is being drawn.
        .sensoryFeedback(.impact(flexibility: .soft), trigger: motion.drawing?.snap) { _, _ in
            motion.drawing != nil
        }
        // One firmer tick when a lift changes the line [tune].
        .sensoryFeedback(.impact(weight: .heavy), trigger: lineChanges)
        // A card that says no, as it comes up.
        .sensoryFeedback(.warning, trigger: failingCard) { _, new in new != nil }
        .onChange(of: reachKey, initial: true) { updateMapReach() }
        .onChange(of: planningKey, initial: true) { updatePlanningReach() }
        .onChange(of: penKey, initial: true) { updatePen() }
        .onChange(of: ringKey, initial: true) { updatePlanningRing() }
        .onChange(of: workshop == nil) { updatePlanningRing() }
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
        // What the design on screen would chart from the ring's airport (4.5 item 7), worked out once per change.
        previewCities = workshop.flatMap { shop in
            store.state.map { shop.wouldChart(on: $0, world: store.world) }
        } ?? []
    }

    /// The newly charted cities with their fade times; Reduce Motion fades them together (16.7 item 9).
    private var chartingReveal: (steps: [ChartingReveal.Step], startedAt: Date)? {
        store.reveal.map {
            (ChartingReveal.steps(for: $0.ids.map(\.code), reduceMotion: reduceMotion), $0.startedAt)
        }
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
        var snapIndex: Int?
    }

    private var penKey: PenKey {
        PenKey(stops: lineStops,
               plane: store.state.flatMap { store.planning.plane(in: $0) },
               routes: store.state?.routes.count ?? 0, idle: store.state?.idlePlanes.count ?? 0,
               snapIndex: motion.drawing?.drawn.snapIndex)
    }

    /// The stops of the line shown: the one being drawn, with the snap as its last, or else the card's.
    private var lineStops: [AirportID] {
        if let drawing = motion.drawing { drawing.drawn.stops } else { store.planning.stops }
    }

    /// What floats above the finger: the card's verdict on the snap, or why a stop is refused.
    private var fingerChip: String? {
        guard let drawing = motion.drawing else { return nil }
        if drawing.refused != nil { return PlanCard.limitChip(maxStops: drawing.maxStops) }
        return drawing.snap == nil ? nil : snapChip
    }

    /// The route card on screen: none while a line is being drawn.
    private var shownCard: PlanCard? {
        store.planning.destination != nil && motion.drawing == nil ? planCard : nil
    }

    private var failingCard: String? {
        shownCard.flatMap { $0.verdict == .fails ? $0.title : nil }
    }

    /// The "Did you mean" chips: the other cities the last change to the line's end could have meant.
    private var alsoHere: [RouteCardView.Other] {
        store.planning.didYouMean.compactMap { id in
            store.world.airport(id).map { RouteCardView.Other(id: id, city: $0.city) }
        }
    }

    /// Where the light, the ring and the names are measured from (Systems Detail 16.2 item 7): the stop a
    /// finger drags from while it draws, else the line's last good stop, else the selected airport.
    private var lightFrom: AirportID? { motion.drawing?.lightStop ?? store.lightFrom }

    private func updatePen() {
        penStretches = []
        planCard = nil
        penCaption = nil
        snapChip = nil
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
        if let index = motion.drawing?.drawn.snapIndex {
            snapChip = PlanCard.fingerChip(stops: stops, at: index, plane: plane, in: state, world: store.world,
                                           maxStops: store.maxStops)
        }
    }

    /// The ring shows while a line is being drawn and while its card is up.
    private struct RingKey: Equatable {
        var from: AirportID?
        var plane: PlaneID?
    }

    private var ringKey: RingKey {
        RingKey(from: lightFrom, plane: store.state.flatMap { store.planning.plane(in: $0) })
    }

    private func updatePlanningRing() {
        guard ringKey.from != nil, workshop == nil, let state = store.state else {
            planningRingKm = []
            return
        }
        planningRingKm = store.planning.ringKm(in: state, world: store.world, from: ringKey.from)
    }

    private func drawRequest() -> DrawRequest? {
        guard let state = store.state,
              let selected = store.planning.drawableAirport(in: state, workshopUp: workshop != nil)
        else { return nil }
        let line = store.planning.destination == nil ? [] : store.planning.stops
        let places = line.compactMap { store.world.airport($0)?.place }
        let card = cardFrame.isEmpty ? nil
            : ScreenRect(x: cardFrame.minX, y: cardFrame.minY, width: cardFrame.width, height: cardFrame.height)
        return DrawRequest(selected: selected, candidates: candidates, line: line,
                           places: places.count == line.count ? places : [], card: card,
                           maxStops: store.maxStops)
    }

    private func openRoute() {
        guard let from = store.selected, let to = store.planning.destination, store.openRoute() else { return }
        if !reduceMotion { motion.settle(from: from, to: to) }
    }

    /// What the map-wide reach depends on: the reached and charted cities and the designs and planes.
    private struct ReachKey: Equatable {
        var reached: Set<AirportID>
        var charted: Set<AirportID>
        var designs: Int
        var fleet: Int
    }

    private var reachKey: ReachKey {
        let state = store.state
        return ReachKey(reached: state?.reached ?? [], charted: state?.charted ?? [],
                        designs: state?.designs.count ?? 0, fleet: state?.fleet.count ?? 0)
    }

    private func updateMapReach() {
        guard let state = store.state else {
            mapBeyond = [:]
            return
        }
        mapBeyond = Engine.chartingResult(of: state, world: store.world).justBeyond
    }

    /// The light's origin and the plane: planning is relative to both (16.2 table and item 7).
    private struct PlanningKey: Equatable {
        var airport: AirportID?
        var plane: PlaneID?
        var workshop: Bool
    }

    private var planningKey: PlanningKey {
        PlanningKey(airport: lightFrom, plane: store.state.flatMap { store.planning.plane(in: $0) },
                    workshop: workshop != nil)
    }

    private func updatePlanningReach() {
        guard workshop == nil, let airport = lightFrom, let state = store.state,
              let plane = store.planning.plane(in: state), let spec = state.fleet[plane]?.spec
        else {
            planningReach = nil
            return
        }
        planningReach = Engine.planningReach(from: airport, spec: spec, world: store.world)
    }

    /// What an airport's dot shows: the core's rule (`DotReach`), so that the chart (4.5) and the planning sets
    /// (16.2 table) are mapped in one tested place.
    private func dotReach(of id: AirportID) -> DotReach {
        DotReach.of(id, charted: store.state?.charted ?? [], mapGaps: mapBeyond, planning: planningReach,
                    showsWhatAStopOpens: lineIsUp)
    }

    /// A line is up or being drawn: the cities its last good stop opens up are seen, even uncharted (4.5 item 7).
    private var lineIsUp: Bool {
        motion.drawing != nil || store.planning.stops.count >= 2
    }

    private func reach(of id: AirportID) -> ReachState { dotReach(of: id).state }

    /// Who a tap may pick or a line may snap to: charted and just-beyond airports, weighted (16.3 item 1).
    private var candidates: [PickCandidate<AirportID>] {
        guard let state = store.state else { return [] }
        let beyond = Set((planningReach?.justBeyond ?? mapBeyond).keys)
        let inReach = planningReach?.inReach ?? []
        return store.airports.compactMap { airport in
            guard reach(of: airport.id) != .uncharted else { return nil }
            return PickCandidate(id: airport.id, place: airport.place,
                                 weight: state.pickWeight(of: airport.id, inReach: inReach, justBeyond: beyond))
        }
    }

    /// The other airports the last tap may have meant, while the one picked is still selected.
    private var gameCardChips: [RouteCardView.Other] {
        guard let selected = store.selected, tapRanking.contains(selected) else { return [] }
        return tapRanking.filter { $0 != selected }.prefix(GlobePick.alsoHereLimit).compactMap { id in
            store.world.airport(id).map { RouteCardView.Other(id: id, city: $0.city) }
        }
    }

    /// The airports to draw, with their tones and what may be named (Systems Detail 16.2).
    private func sceneAirports(for state: GameState, yours: Set<AirportID>) -> [GlobeScene.Airport] {
        let planning = planningReach != nil
        let focus = SelectionFocus.of(planning: store.planning, state: state)
        let gaps = planningReach?.justBeyond ?? mapBeyond
        // While planning only three just-beyond cities are named, smallest gap first.
        // A band-only city is not named while planning; browsing names none with a number (16.2).
        let chosen = JustBeyondNames.choose(gaps.filter { reach(of: $0.key) == .justBeyond }, planning: planning)
        let named = Set(chosen.map(\.id))
        let gapTexts = Dictionary(uniqueKeysWithValues: chosen.compactMap { name in name.text.map { (name.id, $0) } })
        let selected = workshop?.airport ?? store.selected
        let lit = workshop == nil ? lightFrom : nil
        let snap = motion.drawing?.snap
        return store.airports.compactMap { airport in
            let dot = dotReach(of: airport.id)
            let reached = dot.state
            guard reached != .uncharted else { return nil }
            let isYours = yours.contains(airport.id)
            let kind: LabelKind? = if airport.id == selected || airport.id == lit {
                .selected
            } else if airport.id == snap {
                .snapTarget
            } else if reached == .justBeyond {
                named.contains(airport.id) ? .justBeyond : nil
            } else if isYours {
                .yours
            } else if planning {
                nil
            } else if airport.tags.contains(.g) {
                .gateway
            } else if airport.tags.contains(.x) {
                .crossroads
            } else {
                .rest
            }
            return GlobeScene.Airport(
                id: airport.id.code, position: airport.place.unitVector, city: airport.city, state: reached,
                isYours: isYours, inReach: dot.inReach, isJustBeyondForPlane: dot.isJustBeyondForPlane, isBandOnly: dot.isBandOnly,
                isOnSelectedRoute: focus?.cities.contains(airport.id) ?? false,
                isSelected: airport.id == selected, nameKind: kind,
                gapText: reached == .justBeyond ? gapTexts[airport.id] : nil)
        }
    }

    /// The pen, its red stretches, the snap ring and the planning plane's range.
    private func addPlanning(to scene: inout GlobeScene) {
        guard workshop == nil, let from = lightFrom.flatMap(store.world.airport)?.place else { return }
        if !planningRingKm.isEmpty {
            scene.shapedRings.append(RangeRing.points(around: from, distancesKm: planningRingKm))
        }
        // While a drag could start a line, ring where to press: the end of the card's line, or with
        // no card up the selected airport. With a card up the end bar shows too.
        if motion.drawing == nil, let request = drawRequest(),
           let place = store.world.airport(request.line.last ?? request.selected)?.place {
            scene.handle = place.unitVector
            if request.places.count >= 2 {
                scene.endBar = GlobeScene.EndBar(places: request.places, card: request.card,
                                                 maxStops: request.maxStops)
            }
        }
        let places = lineStops.compactMap { store.world.airport($0)?.place }
        // The pen goes through every stop. While the finger holds no snap it bends through the finger: a leg
        // between its two stops, a moved stop's place, or the end of the line (16.3 item 5).
        var pen: [Vector3] = []
        let drawn = motion.drawing?.drawn
        let finger = drawn?.fingerAfter == nil ? nil : motion.penPlace
        for (index, (a, b)) in zip(places, places.dropFirst()).enumerated() {
            if let finger, drawn?.fingerAfter == index {
                pen += GreatCircle.arc(from: a, to: finger) + GreatCircle.arc(from: finger, to: b)
            } else {
                pen += GreatCircle.arc(from: a, to: b)
            }
        }
        if let finger, let after = drawn?.fingerAfter, after == places.count - 1 {
            pen += GreatCircle.arc(from: places.last ?? from, to: finger)
        }
        scene.pen = pen
        // The stops pinned while drawing, or those of the card's line, are ringed full.
        let stops: [AirportID] = if let drawn {
            Array(drawn.stops.dropFirst().dropLast(drawn.fingerAfter == nil ? 1 : 0))
        } else {
            Array(store.planning.via)
        }
        scene.pinned = stops.compactMap { store.world.airport($0)?.place.unitVector }
        // Only while drawing: with the card up, the ring to grab is the one at the end.
        if let snap = motion.drawing?.snap, let place = store.world.airport(snap)?.place {
            scene.snap = place.unitVector
        }
        if places.count >= 2 {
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
        if let state = store.state {
            scene.airports = sceneAirports(for: state, yours: yours)
        }
        scene.dotMode = planningReach == nil ? .browsing : .planning
        scene.keepOut = [cardFrame, gameCardFrame].filter { !$0.isEmpty }.map {
            ScreenRect(x: $0.minX, y: $0.minY, width: $0.width, height: $0.height)
        }
        let focus = store.state.flatMap { SelectionFocus.of(planning: store.planning, state: $0) }
        for route in routes {
            let places = route.stops.compactMap { store.world.airport($0)?.place }
            if let ink = motion.settling, route.stops == [ink.from, ink.to], places.count == 2 {
                scene.settling = GreatCircle.arc(from: places[0], to: places[1])
                scene.inked = ink.progress
            } else {
                scene.arcs += zip(places, places.dropFirst()).map { GlobeScene.Arc(from: $0, to: $1, opacity: SelectionFocus.opacity(of: route.id, in: focus),
                                                                  widthFactor: SelectionFocus.widthFactor(of: route.id, in: focus)) }
            }
            if let state = store.state, let cruise = state.cruiseKmh(of: route, in: store.world),
               let place = Engine.planePosition(on: route, at: state.simTime, cruiseKmh: cruise,
                                                world: store.world) {
                scene.planes.append(place.unitVector)
            }
        }
        if let workshop, let centre = workshop.airport.flatMap(store.world.airport)?.place {
            scene.shapedRings = [RangeRing.points(around: centre, distancesKm: workshop.ringKm)]
            scene.previewLights = previewCities.compactMap { store.world.airport($0)?.place.unitVector }
        }
        addPlanning(to: &scene)
        return scene
    }
}

/// Cash, and what can be done next.
private struct GameCard: View {
    let store: GameStore
    /// The other airports the last tap may have meant (Systems Detail 16.3 item 2).
    let alsoHere: [RouteCardView.Other]
    let choose: (AirportID) -> Void
    let openWorkshop: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            if let problem = store.loadProblem {
                Text(problem)
                Text("It has been left untouched.")
            } else if let state = store.state {
                Text(state.cash.dollars, format: .currency(code: "USD").precision(.fractionLength(0)))
                    .font(.title2.monospacedDigit().bold())
                if store.selected != nil { planeRow(in: state) }
                Text(hint(for: state))
                    .font(.footnote)
                if !alsoHere.isEmpty { chips }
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

    /// The plane the globe is lit for, before any line (Systems Detail 16.3 item 7): a tap takes the next
    /// idle one. With none idle the message says so and the Workshop button is below.
    @ViewBuilder private func planeRow(in state: GameState) -> some View {
        if let plane = PlanningPlane.of(store.planning, in: state, world: store.world) {
            Button(action: store.changePlane) {
                HStack(spacing: 10) {
                    PlaneSilhouette(spec: plane.spec, engines: plane.engines)
                        .frame(width: 64, height: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(plane.name).font(.subheadline.bold())
                        Text("Range \(plane.rangeText)").font(.footnote.monospacedDigit())
                    }
                    if plane.canChange {
                        Image(systemName: "arrow.triangle.2.circlepath").font(.footnote)
                    }
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(!plane.canChange)
            .accessibilityHint(plane.canChange ? "Takes the next idle plane" : "")
        }
    }

    /// One under another when a row of them would not fit. A chip selects that airport and leaves the camera.
    private var chips: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { chipItems }
            VStack(spacing: 6) { chipItems }
        }
        .font(.footnote)
    }

    @ViewBuilder private var chipItems: some View {
        Text("Also here:")
        ForEach(alsoHere) { other in
            Button(other.city) { choose(other.id) }
                .buttonStyle(.bordered)
        }
    }

    private func hint(for state: GameState) -> String {
        if let selected = store.selected, let airport = store.world.airport(selected) {
            return store.planning.message(in: state)
                ?? "From \(airport.city): tap a lit city to start a line."
        }
        if state.routes.isEmpty { return "Tap an airport, then a lit city, to plan a route" }
        let flying = state.routes.values.filter { !$0.planes.isEmpty }.count
        return "\(state.routes.count) route\(state.routes.count == 1 ? "" : "s"), \(flying) flown"
    }
}

#Preview {
    ContentView(store: GameStore(airports: Airports.bundled, planes: Planes.bundled,
                                 wind: Winds.bundled ?? .calm))
}

/// Where the route card is, on its way up to `ContentView`.
private struct CardFrameKey: PreferenceKey {
    static let defaultValue = CGRect.zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) { value = nextValue() }
}

/// Where the airport card is, on its way up to `ContentView`.
private struct GameCardFrameKey: PreferenceKey {
    static let defaultValue = CGRect.zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) { value = nextValue() }
}
