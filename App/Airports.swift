import Foundation
import JBWorld
import OSLog

/// The bundled `airports.json` and `diversion_fields.json`, built by `tools/build_world.py`.
enum Airports {
    /// Read and decoded the first time it is asked for, and once only.
    static let bundled: [Airport] = load(from: .main)

    /// The never-drawn fields the 60-minute band uses. Without them the band silently reverts to the
    /// curated airports alone, so a missing file stops a debug build.
    static let bundledDiversionFields: [DiversionField] = loadDiversionFields(from: .main)

    private static func loadDiversionFields(from bundle: Bundle) -> [DiversionField] {
        guard let url = bundle.url(forResource: "diversion_fields", withExtension: "json") else {
            assertionFailure("diversion_fields.json is missing from the app")
            return []
        }
        do {
            return try DiversionFieldsFile.decode(Data(contentsOf: url))
        } catch {
            Logger(subsystem: "JustBeyond", category: "World").error("\(String(describing: error))")
            assertionFailure("diversion_fields.json is unreadable: \(error)")
            return []
        }
    }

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
