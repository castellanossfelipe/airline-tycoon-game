import Foundation
import JBWorld
import OSLog

/// The bundled `planes_era3.json`, built by `tools/build_planes.py`.
enum Planes {
    /// Read and decoded the first time it is asked for, and once only.
    static let bundled: PlaneCatalog = load(from: .main)

    private static func load(from bundle: Bundle) -> PlaneCatalog {
        guard let url = bundle.url(forResource: "planes_era3", withExtension: "json") else {
            assertionFailure("planes_era3.json is missing from the app")
            return .empty
        }
        do {
            return try PlanesFile.decode(Data(contentsOf: url))
        } catch {
            Logger(subsystem: "JustBeyond", category: "World").error("\(String(describing: error))")
            assertionFailure("planes_era3.json is unreadable: \(error)")
            return .empty
        }
    }
}
