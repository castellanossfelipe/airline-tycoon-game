import Foundation
import JBSim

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

    public static func encode(_ state: GameState) throws -> Data {
        let encoder = JSONEncoder()
        // The same state always gives the same bytes.
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(state)
    }

    public static func decode(_ data: Data) throws -> GameState {
        let supported = GameState.currentSchemaVersion
        do {
            // The version first: a later save may not decode as this build's state at all.
            let found = try JSONDecoder().decode(Header.self, from: data).schemaVersion
            guard found <= supported else { throw SaveError.newerVersion(found: found, supported: supported) }
            // Version 1 is the first, so there is nothing to migrate from.
            guard found == supported else { throw SaveError.unreadable("unknown save version \(found)") }
            return try JSONDecoder().decode(GameState.self, from: data)
        } catch let error as DecodingError {
            throw SaveError.unreadable(String(describing: error))
        }
    }
}
