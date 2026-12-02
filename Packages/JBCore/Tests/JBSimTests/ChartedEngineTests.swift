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
}
