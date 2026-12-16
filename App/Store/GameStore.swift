import Foundation
import JBGeo
import JBSave
import JBSim
import JBWorld
import Observation
import OSLog

/// Holds the game, reads the clock and the save file, and passes everything to the core.
@Observable
final class GameStore {
    /// Nil until loaded, and for good if the save cannot be loaded; then nothing is written.
    private var session: GameSession?
    var state: GameState? { session?.state }
    /// The selected airport, the planning plane and the route card's destination.
    private(set) var planning = Planning()
    var selected: AirportID? { planning.selected }
    private(set) var loadProblem: String?
    private(set) var saveProblem: String?
    /// Routes opened since launch, so that each one can be felt.
    var routesOpened: Int { session?.routesOpened ?? 0 }

    /// The cities the last command charted, nearest first, and when: the globe draws them in (Systems
    /// Detail 16.7 item 9). `revealBatches` counts them, for the one light tick each batch gets.
    struct ChartedReveal: Equatable {
        var ids: [AirportID]
        var startedAt: Date
    }
    private(set) var reveal: ChartedReveal?
    private(set) var revealBatches = 0

    let airports: [Airport]
    let world: World
    /// A line holds at most this many stops. The playtest setting arrives in S2.7; until then a debug
    /// launch argument, `-maxStops N`, may set it. It is never stored.
    let maxStops: Int
    @ObservationIgnored private let file: any SaveStore
    @ObservationIgnored private var mayWrite = false
    @ObservationIgnored private let log = Logger(subsystem: "JustBeyond", category: "Game")

    init(airports: [Airport], planes: PlaneCatalog, wind: WindGrid,
         diversionFields: [DiversionField] = Airports.bundledDiversionFields, file: any SaveStore = FileSaveStore()) {
        self.airports = airports
        world = World(airports: airports, planes: planes, wind: wind, diversionFields: diversionFields)
        self.file = file
        maxStops = Self.launchMaxStops()
    }

    private static func launchMaxStops() -> Int {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let flag = arguments.firstIndex(of: "-maxStops"), arguments.indices.contains(flag + 1),
           let value = Int(arguments[flag + 1]), (2...6).contains(value) {
            return value
        }
        #endif
        return 6
    }

    /// The app is in front: load if there is no game yet, then fly the whole time away at once.
    func activate() {
        if session == nil { load() }
        catchUp()
    }

    /// Reads the clock and advances up to it.
    func catchUp() {
        session?.catchUp(toWallSeconds: Date.now.timeIntervalSince1970)
    }

    func enterBackground() {
        catchUp()
        save()
    }

    /// A tap on the globe, on `picked` or on no airport. It selects; it never opens a route.
    func tap(_ picked: AirportID?) {
        guard state != nil else { return }
        planning.tap(picked)
    }

    /// Forgets the airport selected on the globe.
    func clearSelection() {
        planning.tap(nil)
    }

    /// A line drawn and lifted on an airport: its route card comes up.
    func plan(_ drawn: RouteDrawing<AirportID>.Plan) {
        catchUp()
        planning.finish(drawn)
    }

    func changePlane() {
        if let state { planning.changePlane(in: state) }
    }

    func dismissRouteCard() {
        planning.dismissCard()
    }

    /// Opens the route on the card. True if it opened, and then nothing stays selected.
    @discardableResult
    func openRoute() -> Bool {
        guard let state, let command = planning.routeCommand(in: state), case .success = perform(command)
        else { return false }
        planning = Planning()
        return true
    }

    /// A player's command: saved if it was accepted. Nil if there is no game.
    @discardableResult
    func perform(_ command: Command) -> Result<[Event], CommandError>? {
        catchUp()
        let result = session?.apply(command, world: world)
        switch result {
        case let .success(events):
            let charted = events.flatMap { event -> [AirportID] in
                if case let .charted(ids) = event { ids } else { [] }
            }
            if !charted.isEmpty {
                reveal = ChartedReveal(ids: charted, startedAt: .now)
                revealBatches += 1
            }
            save()
        case let .failure(error): log.error("command refused: \(String(describing: error))")
        case nil: break
        }
        return result
    }

    private func load() {
        let slot: SaveSlot
        do {
            // With the world, a new game and an old save open with everything they reach charted.
            slot = SaveSlot(contents: try file.read(), world: world)
        } catch {
            slot = .refused(.unreadable(error.localizedDescription))
        }
        session = slot.state.map { GameSession(state: $0) }
        mayWrite = slot.mayWrite
        if case let .refused(reason) = slot {
            loadProblem = reason.description
            log.error("save not loaded: \(reason.description)")
        } else {
            loadProblem = nil
        }
    }

    private func save() {
        guard mayWrite, let state else { return }
        do {
            try file.write(SaveFile.encode(state))
            saveProblem = nil
        } catch {
            saveProblem = "Couldn't save: \(error.localizedDescription)"
            log.error("save failed: \(String(describing: error))")
        }
    }
}
