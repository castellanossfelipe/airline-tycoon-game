import Foundation
import JBWorld

/// The bundled `airports.json`, built by `tools/build_world.py`.
enum Airports {
    /// Read and decoded the first time it is asked for, and once only.
    static let bundled: [Airport] = load(from: .main)

    private static func load(from bundle: Bundle) -> [Airport] {
        guard let url = bundle.url(forResource: "airports", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let airports = try? AirportsFile.decode(data)
        else {
            assertionFailure("airports.json is missing from the app or unreadable")
            return []
        }
        return airports
    }
}
