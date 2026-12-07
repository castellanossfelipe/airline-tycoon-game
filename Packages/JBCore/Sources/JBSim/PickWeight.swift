import JBWorld

extension GameState {
    /// Systems Detail 16.3, item 1. Cities in reach, just beyond and far need range data, which
    /// does not exist yet. [tune]
    public func pickWeight(of airport: AirportID) -> Double {
        isOnARoute(airport) ? 1.5 : 1.0
    }

    func isOnARoute(_ airport: AirportID) -> Bool {
        routes.values.contains { $0.stops.contains(airport) }
    }
}
