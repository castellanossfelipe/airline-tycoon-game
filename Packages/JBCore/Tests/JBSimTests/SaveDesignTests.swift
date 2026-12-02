import JBRules
import JBSim
import JBWorld
import Testing

struct SaveDesignTests {
    @Test func savedDesignsAreNumberedInOrder() throws {
        let world = try planeWorld()
        let (one, first) = try Engine.apply(.saveDesign(design("Ocean Dak", tanks: "extra")),
                                            to: .newGame(), world: world).get()
        #expect(first == [.designSaved(DesignID("design-1"))])
        let (two, second) = try Engine.apply(.saveDesign(design("Hauler", "skymaster")),
                                             to: one, world: world).get()
        #expect(second.first == .designSaved(DesignID("design-2")))
        #expect(two.designs == [DesignID("design-1"): design("Ocean Dak", tanks: "extra"),
                                DesignID("design-2"): design("Hauler", "skymaster")])
        #expect(two.designCount == 2)
        // Saving costs nothing.
        #expect(two.cash == GameState.newGame().cash)
    }

    @Test(arguments: ["A", "ABCDEFGHIJKLMNOPQRSTUVWX", "Éclair Über Ångström"])
    func aNameOf1To24CharactersIsAccepted(name: String) throws {
        let result = Engine.apply(.saveDesign(design(name)), to: .newGame(), world: try planeWorld())
        #expect(throws: Never.self) { try result.get() }
    }

    @Test(arguments: [
        (design(""), CommandError.badName),
        (design("ABCDEFGHIJKLMNOPQRSTUVWXY"), .badName),
        (design("Ocean Dak"), .nameTaken),
        (design("oCEAN dAK", tanks: "extra"), .nameTaken),
        (design("New", "concorde"), .unknownOption),
        (design("New", wings: "swept"), .unknownOption),
        (design("New", engines: "jet"), .unknownOption),
        (design("New", tanks: "none"), .unknownOption),
        (design("New", cabin: "bar"), .unknownOption),
        (design("New", "connie"), .notAvailable),
        (design("New", "liner"), .notAvailable),
        (design("New", "whisper"), .notAvailable),
        (design("New", "seven-seas"), .notAvailable),
        (design("New", cabin: "sleeper"), .notAvailable),
        (design("New", cabin: "tourist"), .notAvailable),
        (design("New", cabin: "freighter"), .notAvailable),
        (design("New", cabin: "combi"), .notAvailable),
    ])
    func saveDesignFailsWithAReasonAndChangesNothing(refused: Design, reason: CommandError) throws {
        let world = try planeWorld()
        let (before, _) = try Engine.apply(.saveDesign(design("Ocean Dak")), to: .newGame(), world: world).get()
        var state = before
        switch Engine.apply(.saveDesign(refused), to: state, world: world) {
        case let .success((after, _)):
            state = after
            Issue.record("the design was accepted")
        case let .failure(error):
            #expect(error == reason)
        }
        #expect(state == before)
    }

    /// Systems Detail 3.2: until the calendar, 1950 opens every wing, engine and tank option.
    @Test(arguments: ["standard", "long-span", "short-field"], ["standard", "power", "economy"])
    func everyWingAndEngineOptionIsOffered(wings: String, engines: String) throws {
        for tanks in ["standard", "extra", "ferry"] {
            let wanted = design("New", "skymaster", wings: wings, engines: engines, tanks: tanks)
            let result = Engine.apply(.saveDesign(wanted), to: .newGame(), world: try planeWorld())
            #expect(throws: Never.self) { try result.get() }
        }
    }
}
