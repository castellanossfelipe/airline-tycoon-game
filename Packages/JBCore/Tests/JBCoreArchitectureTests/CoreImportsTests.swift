import Foundation
import Testing

/// The core must stay free of UI frameworks (CLAUDE.md, architecture rules).
@Test func coreSourcesNeverImportUIFrameworks() throws {
    let sources = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBCoreArchitectureTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
        .appendingPathComponent("Sources")
    let walker = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
    let banned = try NSRegularExpression(
        pattern: #"^\s*(?:@\w+\s+)*(?:(?:public|package|internal|private|fileprivate)\s+)?import\s+(?:(?:struct|class|enum|protocol|func|var|let|typealias)\s+)?(SwiftUI|UIKit|RealityKit)\b"#,
        options: [.anchorsMatchLines])

    var scanned = 0
    var violations: [String] = []
    for case let url as URL in walker where url.pathExtension == "swift" {
        scanned += 1
        let text = try String(contentsOf: url, encoding: .utf8)
        let range = NSRange(text.startIndex..., in: text)
        if banned.firstMatch(in: text, range: range) != nil {
            violations.append(url.lastPathComponent)
        }
    }
    #expect(scanned >= 6, "found only \(scanned) source files; is the Sources path right?")
    #expect(violations.isEmpty, "UI framework imported in: \(violations)")
}


/// The app's own screens use the Era 3 theme; only the stress scene keeps the grey box, so that G0's frame
/// numbers still compare (Systems Detail 16.2 item 6).
@Test func appUsesTheEraThemeAndOnlyTheStressSceneUsesTheGreyBox() throws {
    let app = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("App")
    let walker = try #require(FileManager.default.enumerator(at: app, includingPropertiesForKeys: nil))
    var users: [String] = []
    for case let url as URL in walker where url.pathExtension == "swift" {
        let text = try String(contentsOf: url, encoding: .utf8)
        // Not the theme's own definition, and not comments.
        let code = text.split(separator: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
        if url.lastPathComponent != "GlobeTheme.swift", code.contains(where: { $0.contains("greyBox") }) {
            users.append(url.lastPathComponent)
        }
    }
    #expect(users == ["StressScreen.swift"], "the grey box is used by \(users)")
}
