extension GameState {
    /// The planes on no route, in a fixed order.
    public var idlePlanes: [PlaneID] {
        let busy = Set(routes.values.flatMap(\.planes))
        return fleet.keys.filter { !busy.contains($0) }.sorted()
    }
}
