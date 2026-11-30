import Foundation
import JBGeo
import JBRules
import JBSim
import JBWorld

/// The built `planes_era3.json`, as the app bundles it.
func builtPlanes() throws -> PlaneCatalog {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBSimTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()
    return try PlanesFile.decode(Data(contentsOf: root.appendingPathComponent(
        "App/Resources/World/planes_era3.json")))
}

/// `testWorld`'s airports with the planes.
func planeWorld() throws -> World {
    World(airports: [newYork, london, gander].compactMap { testWorld.airport($0) }, planes: try builtPlanes())
}

func design(_ name: String, _ type: String = "dakota", wings: String = "standard",
            engines: String = "standard", tanks: String = "standard", cabin: String = "standard") -> Design {
    Design(name: name, spec: PlaneSpec(type: PlaneTypeID(type), wings: PartID(wings), engines: PartID(engines),
                                       tanks: PartID(tanks), cabin: PartID(cabin)))
}
