import JBSim
import JBWorld
import Testing

struct ApplyRefusalTests {
    private static let unknown = AirportID("ZZZZ")

    @Test(arguments: [
        ([newYork, AirportID("ZZZZ")], CommandError.unknownAirport(AirportID("ZZZZ"))),
        ([newYork, newYork], .repeatedCity(newYork)),
        ([newYork, london, newYork], .repeatedCity(newYork)),
        ([newYork], .tooFewStops),
        ([], .tooFewStops),
    ])
    func createRouteIsRefusedWithAReasonAndTheStateIsUnchanged(stops: [AirportID], reason: CommandError) {
        let before = GameState.newGame()
        var state = before
        let result = Engine.apply(.createRoute(stops: stops, planes: [placeholderPlane]), to: state,
                                  world: testWorld)
        switch result {
        case let .success((after, _)):
            state = after
            Issue.record("the route was accepted")
        case let .failure(error):
            #expect(error == reason)
        }
        #expect(state == before)
    }
}
