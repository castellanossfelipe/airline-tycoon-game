import JBWorld

/// A plane as built: its type and one option per slot (Systems Detail 3.3). It names them; the
/// numbers stay in the catalog.
public struct PlaneSpec: Codable, Equatable, Sendable {
    public var type: PlaneTypeID
    public var wings: PartID
    public var engines: PartID
    public var tanks: PartID
    public var cabin: PartID

    public init(type: PlaneTypeID, wings: PartID = .standard, engines: PartID = .standard,
                tanks: PartID = .standard, cabin: PartID = .standard) {
        self.type = type
        self.wings = wings
        self.engines = engines
        self.tanks = tanks
        self.cabin = cabin
    }

    /// The plane a new game starts with.
    public static let startingDakota = PlaneSpec(type: PlaneTypeID("dakota"))
}
