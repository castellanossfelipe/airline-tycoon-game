import Foundation
import JBGeo

/// The bundled `coastlines.json`, built by `tools/build_coastlines.py`.
enum Coastlines {
    /// Read and decoded the first time it is asked for, and once only.
    static let bundled: Coastline = load(from: .main)

    private static func load(from bundle: Bundle) -> Coastline {
        guard let url = bundle.url(forResource: "coastlines", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(CoastlineFile.self, from: data)
        else {
            assertionFailure("coastlines.json is missing from the app or unreadable")
            return Coastline(fadeFactor: 1, chunks: [])
        }
        return file.coastline
    }
}
