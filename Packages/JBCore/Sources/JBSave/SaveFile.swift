import Foundation
import JBRules
import JBSim
import JBWorld

/// Why a save was not loaded.
public enum SaveError: Error, Equatable, Sendable, CustomStringConvertible {
    /// Written by a later build of the game.
    case newerVersion(found: Int, supported: Int)
    case unreadable(String)

    public var description: String {
        switch self {
        case let .newerVersion(found, supported):
            "This save is from a newer version of the game (save version \(found); this one reads up to \(supported))."
        case let .unreadable(reason):
            "This save can't be read: \(reason)"
        }
    }
}

/// `save.json` (Software Design 7). The shell reads and writes the bytes.
public enum SaveFile {
    private struct Header: Decodable {
        var schemaVersion: Int
    }

    /// The version a save file says it is, without decoding the rest; nil if it has none.
    public static func schemaVersion(of data: Data) -> Int? {
        try? JSONDecoder().decode(Header.self, from: data).schemaVersion
    }

    public static func encode(_ state: GameState) throws -> Data {
        let encoder = JSONEncoder()
        // The same state always gives the same bytes.
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(state)
    }

    /// Loads a save of any version up to this one. `world` lets a migration chart what an old save
    /// reaches (version 2 to 3); without it only the reached cities are charted.
    public static func decode(_ data: Data, world: World? = nil) throws -> GameState {
        let supported = GameState.currentSchemaVersion
        do {
            // The version first: a later save may not decode as this build's state at all.
            let found = try JSONDecoder().decode(Header.self, from: data).schemaVersion
            guard found <= supported else { throw SaveError.newerVersion(found: found, supported: supported) }
            let decoder = JSONDecoder()
            // Each step takes one version's data and returns the next version's.
            switch found {
            case supported: return try decoder.decode(GameState.self, from: data)
            case 2: return Migrations.v2ToV3(try decoder.decode(Migrations.VersionTwo.self, from: data), world: world)
            case 1:
                return Migrations.v2ToV3(
                    Migrations.v1ToV2(try decoder.decode(Migrations.VersionOne.self, from: data)), world: world)
            default: throw SaveError.unreadable("unknown save version \(found)")
            }
        } catch let error as DecodingError {
            throw SaveError.unreadable(String(describing: error))
        }
    }
}
