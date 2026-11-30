import JBWorld

/// The game as the shell holds it: the state, and what has happened that should be felt. The shell
/// reads the clock and the file; the handling of commands is here, where it is tested.
public struct GameSession: Equatable, Sendable {
    public private(set) var state: GameState
    /// Routes opened since the session began, so that each one can be felt.
    public private(set) var routesOpened = 0

    public init(state: GameState) {
        self.state = state
    }

    /// Advances up to the wall-clock time the shell read.
    public mutating func catchUp(toWallSeconds now: Double) {
        state = Engine.catchUp(state, toWallSeconds: now)
    }

    /// A player's command. A refused one changes nothing.
    public mutating func apply(_ command: Command, world: World) -> Result<[Event], CommandError> {
        Engine.apply(command, to: state, world: world).map { new, events in
            state = new
            // Only a route that opened gives the route haptic.
            routesOpened += events.count { if case .routeCreated = $0 { true } else { false } }
            return events
        }
    }
}
