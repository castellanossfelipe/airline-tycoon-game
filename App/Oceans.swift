import Foundation
import JBGeo
import JBWorld
import OSLog

/// The bundled `oceans.bin`, built by `tools/build_oceans.py`.
enum Oceans {
    /// Read and decoded the first time it is asked for, and once only.
    static let bundled: OceanMap? = load(from: .main)

    private static func load(from bundle: Bundle) -> OceanMap? {
        guard let url = bundle.url(forResource: "oceans", withExtension: "bin") else {
            assertionFailure("oceans.bin is missing from the app")
            return nil
        }
        do {
            return try OceanMapFile.decode(Data(contentsOf: url))
        } catch {
            Logger(subsystem: "JustBeyond", category: "World").error("\(String(describing: error))")
            assertionFailure("oceans.bin is unreadable: \(error)")
            return nil
        }
    }
}
