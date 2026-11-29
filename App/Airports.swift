import Foundation
import JBWorld
import OSLog

/// The bundled `airports.json`, built by `tools/build_world.py`.
enum Airports {
    /// Read and decoded the first time it is asked for, and once only.
    static let bundled: [Airport] = load(from: .main)

    private static func load(from bundle: Bundle) -> [Airport] {
        guard let url = bundle.url(forResource: "airports", withExtension: "json") else {
            assertionFailure("airports.json is missing from the app")
            return []
        }
        do {
            return try AirportsFile.decode(Data(contentsOf: url))
        } catch {
            Logger(subsystem: "JustBeyond", category: "World").error("\(String(describing: error))")
            assertionFailure("airports.json is unreadable: \(error)")
            return []
        }
    }
}
