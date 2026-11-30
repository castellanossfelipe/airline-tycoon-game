import Foundation
import JBGeo
import JBWorld
import OSLog

/// The bundled `wind.bin`, built by `tools/build_wind.py`.
enum Winds {
    /// Read and decoded the first time it is asked for, and once only.
    static let bundled: WindGrid? = load(from: .main)

    private static func load(from bundle: Bundle) -> WindGrid? {
        guard let url = bundle.url(forResource: "wind", withExtension: "bin") else {
            assertionFailure("wind.bin is missing from the app")
            return nil
        }
        do {
            return try WindFile.decode(Data(contentsOf: url))
        } catch {
            Logger(subsystem: "JustBeyond", category: "World").error("\(String(describing: error))")
            assertionFailure("wind.bin is unreadable: \(error)")
            return nil
        }
    }
}
