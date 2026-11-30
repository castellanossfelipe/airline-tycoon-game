import Foundation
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
    private(set) var selected: AirportID?
    private(set) var loadProblem: String?
    private(set) var saveProblem: String?
    /// Routes opened since launch, so that each one can be felt.
    var routesOpened: Int { session?.routesOpened ?? 0 }

    let airports: [Airport]
    let world: World
    @ObservationIgnored private let file: any SaveStore
    @ObservationIgnored private var mayWrite = false
    @ObservationIgnored private let log = Logger(subsystem: "JustBeyond", category: "Game")

    init(airports: [Airport], planes: PlaneCatalog, file: any SaveStore = FileSaveStore()) {
        self.airports = airports
        world = World(airports: airports, planes: planes)
        self.file = file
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

    /// A tap on the globe, on `picked` or on no airport.
    func tap(_ picked: AirportID?) {
        catchUp()
        guard let current = state else { return }
        let tap = RouteTap(on: picked, selected: selected, state: current)
        selected = tap.selected
        if let command = tap.command { perform(command) }
    }

    /// Forgets the airport selected on the globe, so that no later tap finishes a route from it.
    func clearSelection() {
        selected = nil
    }

    /// A player's command: saved if it was accepted. Nil if there is no game.
    @discardableResult
    func perform(_ command: Command) -> Result<[Event], CommandError>? {
        catchUp()
        let result = session?.apply(command, world: world)
        switch result {
        case .success: save()
        case let .failure(error): log.error("command refused: \(String(describing: error))")
        case nil: break
        }
        return result
    }

    private func load() {
        let slot: SaveSlot
        do {
            slot = SaveSlot(contents: try file.read())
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
