import JBRules
import JBSim
import JBWorld
import Testing

/// A rich game with one saved design, "Dak".
private func gameWithDak() throws -> GameState {
    var state = GameState.newGame()
    state.cash = Money(1_000_000)
    return try Engine.apply(.saveDesign(design("Dak")), to: state, world: planeWorld()).get().0
}

private let dak = DesignID("design-1")
private let long25 = "ABCDEFGHIJKLMNOPQRSTUVWXY"
private let long24 = "ABCDEFGHIJKLMNOPQRSTUVWX"

/// The command is refused for that reason, and the state it was given is as it was.
private func expectRefusal(_ command: Command, _ reason: CommandError) throws {
    let before = try gameWithDak()
    var state = before
    switch Engine.apply(command, to: state, world: try planeWorld()) {
    case let .success((after, _)):
        state = after
        Issue.record("the command was accepted")
    case let .failure(error):
        #expect(error == reason)
    }
    #expect(state == before)
}

private func bought(named name: String) throws -> String {
    let (state, _) = try Engine.apply(.buyPlane(dak, name: name), to: gameWithDak(), world: planeWorld()).get()
    return try #require(state.fleet[PlaneID("plane-2")]).name
}

@Test(arguments: [" ", "     ", "\t", " \n "])
func aDesignNameOfOnlySpacesIsRefusedAndStateIsUnchanged(name: String) throws {
    try expectRefusal(.saveDesign(design(name)), .badName)
}

@Test func aDesignNameOver24CharactersIsRefusedAndStateIsUnchanged() throws {
    try expectRefusal(.saveDesign(design(long25)), .badName)
}

@Test(arguments: [("  Shamrock  ", "Shamrock"), ("\tSt Brendan\n", "St Brendan"), ("  \(long24)  ", long24)])
func aPlaneNameIsTrimmedBeforeItIsStored(given: String, stored: String) throws {
    #expect(try bought(named: given) == stored)
}

@Test func aDesignNameIsTrimmedBeforeItIsStored() throws {
    let (state, _) = try Engine.apply(.saveDesign(design("  \(long24)  ")), to: gameWithDak(),
                                      world: planeWorld()).get()
    #expect(state.designs[DesignID("design-2")]?.name == long24)
}

@Test(arguments: [" Dak", "dak ", "  DAK  "])
func aDesignNameThatDiffersOnlyInSpacesOrCaseIsTaken(name: String) throws {
    try expectRefusal(.saveDesign(design(name)), .nameTaken)
}

/// A save from the build before this one may hold a name with spaces round it.
@Test func aNameHeldWithSpacesIsStillTaken() throws {
    var state = GameState.newGame()
    state.designs = [dak: design(" Dak ")]
    #expect(throws: CommandError.nameTaken) {
        try Engine.apply(.saveDesign(design("Dak")), to: state, world: planeWorld()).get()
    }
}

@Test func anEmptyPlaneNameMeansThePlaneIsUnnamed() throws {
    #expect(try bought(named: "") == "")
}

@Test(arguments: [" ", "    ", "\n", long25])
func aPlaneNameOfOnlySpacesOrOver24CharactersIsRefusedAndStateIsUnchanged(name: String) throws {
    try expectRefusal(.buyPlane(dak, name: name), .badName)
}

@Test func aPlaneNameMayBeRepeated() throws {
    let world = try planeWorld()
    let (one, _) = try Engine.apply(.buyPlane(dak, name: "Dak"), to: gameWithDak(), world: world).get()
    let (two, _) = try Engine.apply(.buyPlane(dak, name: "Dak"), to: one, world: world).get()
    #expect(two.fleet.values.filter { $0.name == "Dak" }.count == 2)
}
