import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

// Systems Detail 4.5 inside `Engine.apply`, on the built world (the New York start, KLGA).

struct ChartedEngineTests {
    private func charted(_ state: GameState) -> Set<String> {
        Set(state.charted.map(\.code))
    }

    @Test func savingDesignChartsWhatItCanReach() throws {
        let world = try builtWorld()
        let start = GameState.newGame()
        #expect(charted(start) == ["KLGA"])
        let (after, _) = try Engine.apply(.saveDesign(design("Sky", "skymaster")), to: start, world: world).get()
        // A stock Skymaster flies New York to Gander (Systems Detail 17); the fleet's Dakota flies to Montreal.
        #expect(charted(after).contains("CYQX"))
        #expect(charted(after).contains("CYUL"))
        #expect(after.reached == [AirportID("KLGA")])
    }

    @Test func openingRouteMakesEveryStopReached() throws {
        let world = try builtWorld()
        let start = game(flying: ["skymaster"])
        let (after, _) = try Engine.apply(
            .createRoute(stops: ["KLGA", "CYQX"].map { AirportID($0) }, planes: [PlaneID("plane-1")]),
            to: start, world: world).get()
        #expect(after.reached == [AirportID("KLGA"), AirportID("CYQX")])
    }

    @Test func openingRouteChartsFromItsNewStops() throws {
        let world = try builtWorld()
        let start = game(flying: ["skymaster"])
        // Shannon is 4,943 km from New York: out of a Skymaster's reach from there.
        #expect(!charted(try Engine.apply(.saveDesign(design("Sky", "skymaster")), to: start, world: world)
            .get().0).contains("EINN"))
        let (after, _) = try Engine.apply(
            .createRoute(stops: ["KLGA", "CYQX"].map { AirportID($0) }, planes: [PlaneID("plane-1")]),
            to: start, world: world).get()
        #expect(charted(after).contains("EINN"))
    }

    @Test func chartedEventListsNewCitiesNearestFirst() throws {
        let world = try builtWorld()
        let start = GameState.newGame()
        let (after, events) = try Engine.apply(.saveDesign(design("Sky", "skymaster")), to: start,
                                               world: world).get()
        #expect(events.count == 2)
        guard case let .charted(cities)? = events.last else {
            Issue.record("no charted event: \(events)")
            return
        }
        // Exactly what was added, nearest to the city the airline stands in first.
        #expect(Set(cities) == after.charted.subtracting(start.charted))
        let new = try #require(world.airport(AirportID("KLGA")))
        let distances = try cities.map { id in
            GreatCircle.distanceKm(from: new.place, to: try #require(world.airport(id)).place)
        }
        #expect(cities.count > 3)
        #expect(distances == distances.sorted())
    }

    @Test func chartingAGameAddsWhatItsReachFliesToAndNeverRemoves() throws {
        let world = try builtWorld()
        // A new game charts only its start city until the shell asks (`Engine.charting`): the
        // starting Dakota then charts Montreal (Systems Detail 17).
        var state = GameState.newGame()
        #expect(charted(state) == ["KLGA"])
        // A city charted by something no longer in the fleet stays.
        state.charted.insert(AirportID("EGLL"))
        let after = Engine.charting(state, world: world)
        #expect(charted(after).contains("CYUL"))
        #expect(charted(after).contains("EGLL"))
        #expect(after.charted.isSuperset(of: state.charted))
        #expect(after.reached == state.reached)
        // Charting twice changes nothing more.
        #expect(Engine.charting(after, world: world) == after)
    }

    @Test func buyingPlaneChartsNothingNewWhenItsDesignIsSaved() throws {
        let world = try builtWorld()
        let (saved, _) = try Engine.apply(.saveDesign(design("Sky", "skymaster")), to: GameState.newGame(),
                                          world: world).get()
        var rich = saved
        rich.cash = Money(10_000_000)
        let (bought, events) = try Engine.apply(.buyPlane(DesignID("design-1"), name: "Sky One"), to: rich,
                                                world: world).get()
        #expect(bought.charted == saved.charted)
        #expect(events == [.planeBought(PlaneID("plane-2"))])
    }

    @Test func buyingPlaneChartsWhatItsDesignAddsToAnOlderReach() throws {
        // A design saved when the reach was smaller is bought into a larger one: nothing was new.
        // The reverse: a state whose charted set lags behind its designs is caught up by a buy.
        let world = try builtWorld()
        var state = GameState.newGame()
        state.designs[DesignID("design-1")] = Design(name: "Sky", spec: PlaneSpec(type: PlaneTypeID("skymaster")))
        state.designCount = 1
        state.cash = Money(10_000_000)
        let (after, events) = try Engine.apply(.buyPlane(DesignID("design-1"), name: ""), to: state,
                                               world: world).get()
        #expect(charted(after).contains("CYQX"))
        #expect(events.count == 2)
    }

    @Test func commandThatChartsNothingEmitsNoEvent() throws {
        let world = try builtWorld()
        let (one, _) = try Engine.apply(.saveDesign(design("Sky", "skymaster")), to: GameState.newGame(),
                                        world: world).get()
        // A second design with the same reach adds no city.
        let (two, events) = try Engine.apply(.saveDesign(design("Sky Two", "skymaster")), to: one,
                                             world: world).get()
        #expect(two.charted == one.charted)
        #expect(events == [.designSaved(DesignID("design-2"))])
    }

    @Test func refusedCommandIsAFailureThatCarriesNeitherStateNorEvents() throws {
        let world = try builtWorld()
        let (before, _) = try Engine.apply(.saveDesign(design("Sky", "skymaster")), to: GameState.newGame(),
                                           world: world).get()
        // Each refusal would chart (a design that reaches far; a route to a far city) if it applied.
        let refused: [Command] = [
            .saveDesign(design("Sky", "skymaster")),  // the name is taken
            .saveDesign(design("Seven", "seven-seas")),  // not available yet
            .createRoute(stops: [AirportID("KLGA"), AirportID("NOPE")], planes: [PlaneID("plane-1")]),
            .buyPlane(DesignID("design-9"), name: ""),
        ]
        for command in refused {
            switch Engine.apply(command, to: before, world: world) {
            case .success: Issue.record("accepted: \(command)")
            case .failure: break
            }
        }
    }

    // MARK: Golden: the sets never shrink, and time does not chart (4.5 item 6, no calendar until M3)

    /// A year of play: save, buy, open a route, then a year of flight hours at a time.
    @Test func chartedSetNeverShrinksAcrossSaveBuyOpenAndAYearOfAdvance() throws {
        let world = try builtWorld()
        var state = GameState.newGame()
        state.cash = Money(50_000_000)
        var seen = state.charted
        func step(_ next: GameState, _ what: String) {
            #expect(next.charted.isSuperset(of: seen), "\(what) un-charted \(seen.subtracting(next.charted))")
            #expect(next.reached.isSuperset(of: state.reached), "\(what) un-reached a city")
            seen = next.charted
            state = next
        }
        step(try Engine.apply(.saveDesign(design("Sky", "skymaster")), to: state, world: world).get().0, "save")
        step(try Engine.apply(.buyPlane(DesignID("design-1"), name: "Sky One"), to: state, world: world).get().0, "buy")
        step(try Engine.apply(.createRoute(stops: ["KLGA", "CYQX"].map { AirportID($0) },
                                           planes: [PlaneID("plane-2")]), to: state, world: world).get().0, "open")
        step(try Engine.apply(.saveDesign(design("Ocean Dak", tanks: "extra")), to: state, world: world).get().0, "save again")
        for _ in 0..<12 {
            step(Engine.advance(state, by: FlightHours(8_760 / 12)), "advance")
        }
        step(Engine.charting(state, world: world), "chart again")
        #expect(charted(state).contains("EINN"))  // Shannon, from Gander with the Skymaster
    }

    @Test func advancingTenHoursEqualsTenOneHourSteps() throws {
        let world = try builtWorld()
        let (start, _) = try Engine.apply(.saveDesign(design("Sky", "skymaster")), to: GameState.newGame(),
                                          world: world).get()
        var stepped = start
        for _ in 0..<10 { stepped = Engine.advance(stepped, by: FlightHours(1)) }
        let once = Engine.advance(start, by: FlightHours(10))
        #expect(once.charted == stepped.charted)
        #expect(once.reached == stepped.reached)
        // And time alone charts nothing: no calendar until M3.
        #expect(once.charted == start.charted)
    }

    @Test func watchedEqualsAway() throws {
        let world = try builtWorld()
        var start = try Engine.apply(.saveDesign(design("Sky", "skymaster")), to: GameState.newGame(),
                                     world: world).get().0
        start.wallClockSeconds = 1_000
        // Ten minutes away (ten flight hours at 60 s each), against the same ten hours watched.
        let away = Engine.catchUp(start, toWallSeconds: 1_600)
        var watched = start
        for _ in 0..<10 { watched = Engine.advance(watched, by: FlightHours(1)) }
        #expect(away.charted == watched.charted)
        #expect(away.reached == watched.reached)
        #expect(away.simTime == watched.simTime)
    }

    // MARK: Preview (4.5 item 7)

    private func routePreview(_ stops: [String], on state: GameState, world: World,
                              alsoReached: Set<AirportID> = []) throws -> RoutePreview {
        let command = Command.createRoute(stops: stops.map { AirportID($0) }, planes: [PlaneID("plane-1")])
        let answer = Engine.preview(command, on: state, world: world, alsoReached: alsoReached)
        guard case let .route(route) = answer else {
            Issue.record("no route preview: \(answer)")
            throw CancellationError()
        }
        return route
    }

    @Test func previewWouldChartListsWhatTheCommandWouldAdd() throws {
        let world = try builtWorld()
        let state = game(flying: ["skymaster"])
        let route = try routePreview(["KLGA", "CYQX"], on: state, world: world)
        // Exactly what `apply` then adds, in the order its event lists them.
        let command = Command.createRoute(stops: ["KLGA", "CYQX"].map { AirportID($0) }, planes: [PlaneID("plane-1")])
        let (applied, events) = try Engine.apply(command, to: state, world: world).get()
        #expect(Set(route.wouldChart) == applied.charted.subtracting(state.charted))
        guard case let .charted(listed)? = events.last else {
            Issue.record("no charted event")
            return
        }
        #expect(route.wouldChart == listed)
        #expect(route.wouldChart.contains(AirportID("EINN")))
    }

    @Test func previewCountsAlsoReachedAsReached() throws {
        let world = try builtWorld()
        let state = game(flying: ["skymaster"])
        let gander = AirportID("CYQX")
        // A route to Montreal: Shannon is out of reach of New York and of Montreal.
        let plain = try routePreview(["KLGA", "CYUL"], on: state, world: world)
        #expect(!plain.wouldChart.contains(AirportID("EINN")))
        // With Gander counted as reached (the pen last snapped there), Shannon shows from it.
        let drawn = try routePreview(["KLGA", "CYUL"], on: state, world: world, alsoReached: [gander])
        #expect(drawn.wouldChart.contains(AirportID("EINN")))
        // A line of one stop is refused as a route, yet still shows what its end would reach.
        let line = Command.createRoute(stops: [AirportID("KLGA")], planes: [])
        #expect(Engine.preview(line, on: state, world: world, alsoReached: [gander]) == .refused(.tooFewStops))
        #expect(Engine.wouldChart(line, on: state, world: world, alsoReached: [gander])
            .contains(AirportID("EINN")))
        // It is only a preview: the state does not say Gander was reached.
        #expect(state.reached == [AirportID("KLGA")])
    }

    @Test func previewNeverChangesState() throws {
        let world = try builtWorld()
        let state = game(flying: ["skymaster"])
        let command = Command.createRoute(stops: ["KLGA", "CYQX"].map { AirportID($0) }, planes: [PlaneID("plane-1")])
        var session = GameSession(state: state)
        _ = Engine.preview(command, on: session.state, world: world, alsoReached: [AirportID("EINN")])
        _ = Engine.wouldChart(.saveDesign(design("Sky", "skymaster")), on: session.state, world: world)
        _ = Engine.wouldChart(command, on: session.state, world: world)
        #expect(session.state == state)
        // Applying afterwards still gives what the preview said, from the untouched state.
        let events = try session.apply(command, world: world).get()
        #expect(events.contains { if case .charted = $0 { true } else { false } })
        #expect(session.state.reached == [AirportID("KLGA"), AirportID("CYQX")])
    }
}
