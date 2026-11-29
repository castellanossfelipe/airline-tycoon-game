import Foundation

/// A built file in `App/Resources/World`, as the app bundles it.
func builtWorldFile(_ name: String) throws -> Data {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBWorldTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()
    return try Data(contentsOf: root.appendingPathComponent("App/Resources/World/\(name)"))
}
