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
    private(set) var state: GameState?
    private(set) var selected: AirportID?
    private(set) var loadProblem: String?
    private(set) var saveProblem: String?
    /// Routes opened since launch, so that each one can be felt.
    private(set) var routesOpened = 0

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
        if state == nil { load() }
        catchUp()
    }

    /// Reads the clock and advances up to it.
    func catchUp() {
        guard let current = state else { return }
        state = Engine.catchUp(current, toWallSeconds: Date.now.timeIntervalSince1970)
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
        if let command = tap.command { apply(command, to: current) }
    }

    private func apply(_ command: Command, to current: GameState) {
        switch Engine.apply(command, to: current, world: world) {
        case let .success((new, _)):
            state = new
            routesOpened += 1
            save()
        case let .failure(error):
            log.error("command refused: \(String(describing: error))")
        }
    }

    private func load() {
        let slot: SaveSlot
        do {
            slot = SaveSlot(contents: try file.read())
        } catch {
            slot = .refused(.unreadable(error.localizedDescription))
        }
        state = slot.state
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
