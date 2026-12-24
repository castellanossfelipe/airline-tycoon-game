import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

// S1.6d T2: a line is built by tapping (Systems Detail 16.3 item 6). Each tap is judged by the rules of the
// doc; the Dakota at New York is the plane. Halifax is in reach of New York both ways, Gander is just beyond
// (+511 km the way back) and works from Halifax both ways, Shannon fails from Halifax.

private let halifax = AirportID("CYHZ")
private let boston = AirportID("KBOS")
private let philadelphia = AirportID("KPHL")
private let shannon = AirportID("EINN")
private let montreal = AirportID("CYUL")

private let world = try! builtWorld()
private let state = GameState.newGame()

/// New York selected, with a tap's context.
private func selected(_ airport: AirportID = newYork) -> Planning {
    var planning = Planning()
    planning.select(airport)
    return planning
}

@discardableResult
private func tap(_ planning: inout Planning, _ picked: AirportID?, alsoHere: [AirportID] = [],
                 maxStops: Int = 6) -> Planning.TapOutcome {
    planning.tap(picked, alsoHere: alsoHere, in: state, world: world, maxStops: maxStops)
}

/// New York selected and the stops tapped one after the other.
private func tapped(_ cities: AirportID...) -> Planning {
    var planning = selected()
    for city in cities { tap(&planning, city) }
    return planning
}

// MARK: - The golden

@Test func newYorkHalifaxGanderInThreeTaps() throws {
    var planning = Planning()
    tap(&planning, newYork)
    #expect(planning.selected == newYork)
    tap(&planning, halifax)
    tap(&planning, gander)
    #expect(planning.stops == [newYork, halifax, gander])
    // Gander is lit from Halifax; every leg works both ways.
    let fromHalifax = Engine.planningReach(from: halifax, spec: .startingDakota, world: world)
    #expect(fromHalifax.inReach.contains(gander))
    let command = try #require(planning.routeCommand(in: state))
    guard case let .route(route) = Engine.preview(command, on: state, world: world) else {
        Issue.record("no preview")
        return
    }
    #expect(route.works)
    #expect(route.legs.allSatisfy { $0.out.margin ?? -1 >= 0 && $0.back.margin ?? -1 >= 0 })
    let (opened, _) = try Engine.apply(command, to: state, world: world).get()
    #expect(opened.routes.values.first?.stops == [newYork, halifax, gander])
}

// MARK: - A tap on a city

@Test func aTapOnALitCityStartsALineFromTheSelectedAirport() {
    var planning = selected()
    #expect(tap(&planning, halifax) == .lineChanged)
    #expect(planning.selected == newYork)
    #expect(planning.stops == [newYork, halifax])
    #expect(planning.destination == halifax)
}

@Test func aTapOnAJustBeyondCityStartsALineToo() {
    // A stop that fails is a question, not a stop: the line is drawn and the card says why.
    var planning = selected()
    tap(&planning, gander)
    #expect(planning.stops == [newYork, gander])
}

@Test func aTapOnALitCityGoesOnFromTheLastStop() {
    var planning = tapped(halifax)
    tap(&planning, gander)
    #expect(planning.stops == [newYork, halifax, gander])
}

@Test func aTapOnTheLastStopTakesItOut() {
    var planning = tapped(halifax, gander)
    #expect(tap(&planning, gander) == .lineChanged)
    #expect(planning.stops == [newYork, halifax])
    #expect(planning.lightOrigin(in: state, world: world) == halifax)
}

@Test func aTapOnTheLastStopOfATwoStopLineClosesTheCardAndKeepsTheStartSelected() {
    var planning = tapped(halifax)
    tap(&planning, halifax)
    #expect(planning.destination == nil)
    #expect(planning.stops.isEmpty)
    #expect(planning.selected == newYork)
}

@Test func theNextTapReplacesAFailingLastStop() {
    var planning = tapped(gander)
    #expect(planning.lightOrigin(in: state, world: world) == newYork)
    // So: tap Gander, read the gap, tap Halifax, tap Gander.
    tap(&planning, halifax)
    #expect(planning.stops == [newYork, halifax])
    tap(&planning, gander)
    #expect(planning.stops == [newYork, halifax, gander])
    // A failing stop after Halifax is replaced too, and the stops before it are kept.
    var other = tapped(halifax, shannon)
    tap(&other, gander)
    #expect(other.stops == [newYork, halifax, gander])
}

@Test func aTapOnAQuietCityWithNoLineSelectsIt() {
    var planning = selected()
    #expect(tap(&planning, london) == .selected)
    #expect(planning.selected == london)
    #expect(planning.destination == nil)
}

@Test func aTapOnAQuietCityWithALineUpIsTriedAndTheLinesStopsAreKept() {
    var planning = tapped(halifax, gander)
    tap(&planning, london)
    // Gander is good, so London goes on from it, and fails.
    #expect(planning.stops == [newYork, halifax, gander, london])
    #expect(planning.selected == newYork)
    #expect(planning.lightOrigin(in: state, world: world) == gander)
}

@Test func aTapOnTheStartOrAMiddleStopChangesNothing() {
    var planning = tapped(halifax, gander)
    let before = planning
    #expect(tap(&planning, newYork) == .unchanged)
    #expect(tap(&planning, halifax) == .unchanged)
    #expect(planning == before)
}

@Test func aTapOnTheSelectedAirportWithNoLineChangesNothing() {
    var planning = selected()
    #expect(tap(&planning, newYork) == .unchanged)
    #expect(planning.selected == newYork)
}

@Test func anEmptyTapKeepsTheLineAndDeselectsWithoutOne() {
    var planning = tapped(halifax)
    #expect(tap(&planning, nil) == .unchanged)
    #expect(planning.stops == [newYork, halifax])
    var bare = selected()
    tap(&bare, nil)
    #expect(bare.selected == nil)
}

@Test func withNoIdlePlaneATapOnlySelects() throws {
    var busy = state
    busy = try Engine.apply(.createRoute(stops: [newYork, philadelphia], planes: [PlaneID("plane-1")]),
                            to: busy, world: world).get().0
    var planning = selected()
    planning.tap(halifax, in: busy, world: world)
    #expect(planning.selected == halifax)
    #expect(planning.destination == nil)
}

@Test func atMaxStopsATapIsRefused() {
    var planning = tapped(halifax, gander)
    let before = planning
    #expect(tap(&planning, boston, maxStops: 3) == .refused(maxStops: 3))
    #expect(planning == before)
    #expect(PlanCard.limitChip(maxStops: 3) == "A line holds 3 stops")
}

@Test func withMaxStopsTwoATapReplacesTheEnd() {
    var planning = tapped(halifax)
    #expect(tap(&planning, boston, maxStops: 2) == .lineChanged)
    #expect(planning.stops == [newYork, boston])
    // From the start alone it starts the line.
    var fresh = selected()
    tap(&fresh, halifax, maxStops: 2)
    #expect(fresh.stops == [newYork, halifax])
}

@Test func aFailingStopAtMaxStopsIsReplacedNotRefused() {
    var planning = tapped(halifax, shannon)
    #expect(tap(&planning, gander, maxStops: 3) == .lineChanged)
    #expect(planning.stops == [newYork, halifax, gander])
}

@Test func aSecondTapOnANeighbourGoesOnAndIsNotACorrection() {
    // Boston then Philadelphia is a real route, as London then Paris is at zoom 1.
    var planning = tapped(boston)
    tap(&planning, philadelphia)
    #expect(planning.stops == [newYork, boston, philadelphia])
}

// MARK: - Did you mean

@Test func aDidYouMeanChipSwapsTheStopJustTapped() {
    var planning = selected()
    tap(&planning, halifax, alsoHere: [boston, montreal])
    #expect(planning.didYouMean == [boston, montreal])
    planning.swapEnd(to: boston)
    #expect(planning.stops == [newYork, boston])
    // The one swapped out is now the alternative.
    #expect(planning.didYouMean == [halifax, montreal])
}

@Test func aSwapOnALongerLineKeepsTheStopsBefore() {
    var planning = tapped(halifax)
    tap(&planning, gander, alsoHere: [montreal])
    planning.swapEnd(to: montreal)
    #expect(planning.stops == [newYork, halifax, montreal])
}

@Test func thereAreNoChipsForACityAlreadyOnTheLineOrAfterAnotherChange() {
    var planning = selected()
    tap(&planning, halifax, alsoHere: [newYork, boston])
    #expect(planning.didYouMean == [boston])
    // Another tap, with nobody near, leaves no chips.
    tap(&planning, gander)
    #expect(planning.didYouMean.isEmpty)
}

// MARK: - Undo

@Test func undoTakesBackTheLastChangeWhetherTappedOrDragged() {
    var planning = tapped(halifax, gander)
    // A drag moves the end to Boston.
    planning.finish(.init(from: newYork, to: boston, via: [halifax, gander]))
    #expect(planning.canUndo)
    planning.undo()
    #expect(planning.stops == [newYork, halifax, gander])
    planning.undo()
    #expect(planning.stops == [newYork, halifax])
    planning.undo()
    // Back to the start alone: no line, the start stays selected, nothing more to take back.
    #expect(planning.destination == nil)
    #expect(planning.selected == newYork)
    #expect(!planning.canUndo)
}

@Test func undoAfterTakingAStopOutPutsItBack() {
    var planning = tapped(halifax, gander)
    tap(&planning, gander)
    #expect(planning.stops == [newYork, halifax])
    planning.undo()
    #expect(planning.stops == [newYork, halifax, gander])
}

@Test func aDragThatLeavesTheLineAsItWasIsNoStep() {
    var planning = tapped(halifax)
    planning.finish(.init(from: newYork, to: halifax))
    #expect(planning.stops == [newYork, halifax])
    planning.undo()
    #expect(planning.destination == nil)
}

@Test func openingOrClosingTheCardClearsTheUndoSteps() {
    var planning = tapped(halifax, gander)
    #expect(planning.canUndo)
    planning.dismissCard()
    #expect(!planning.canUndo)
    // A new line starts with its own steps, none of the old ones.
    tap(&planning, halifax)
    planning.undo()
    #expect(planning.destination == nil)
    #expect(!planning.canUndo)
    // Selecting another city clears them too.
    var other = tapped(halifax, gander)
    other.select(boston)
    #expect(!other.canUndo)
}

@Test func theNextDragFromTheStartIsAStepToo() {
    var planning = selected()
    planning.finish(.init(from: newYork, to: halifax))
    #expect(planning.canUndo)
    planning.undo()
    #expect(planning.destination == nil)
}

// MARK: - Double-tap

@Test func aDoubleTapLeavesTheLineAsItWasBeforeTheFirstTap() {
    // Both taps are delivered, then the double-tap: the first tap went on to Gander, the second to Montreal.
    var planning = tapped(halifax)
    planning.forgetTaps()
    let before = planning
    tap(&planning, gander)
    tap(&planning, montreal)
    planning.doubleTapped()
    #expect(planning == before)
    #expect(planning.stops == [newYork, halifax])
}

@Test func aDoubleTapWithNoLineBeforeLeavesNoLine() {
    var planning = selected()
    tap(&planning, halifax)
    tap(&planning, halifax)
    planning.doubleTapped()
    #expect(planning.destination == nil)
    #expect(planning.selected == newYork)
    #expect(!planning.canUndo)
}

@Test func aDoubleTapKeepsASelectionTheTapsMade() {
    // Tapping a quiet city selects it, as ever; the zoom is on top of that.
    var planning = selected()
    tap(&planning, london)
    tap(&planning, london)
    planning.doubleTapped()
    #expect(planning.selected == london)
}

@Test func aDoubleTapOnlyTakesBackTheTapsOfItsOwnRun() {
    var planning = tapped(halifax)
    planning.forgetTaps()   // a pause: the shell starts a new run
    tap(&planning, gander)
    planning.doubleTapped()
    #expect(planning.stops == [newYork, halifax])
    // With nothing to take back it changes nothing.
    planning.doubleTapped()
    #expect(planning.stops == [newYork, halifax])
}
