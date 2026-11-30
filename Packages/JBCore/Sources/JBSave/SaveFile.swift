import Foundation
import JBSim

/// `save.json` (Software Design 7). The shell reads and writes the bytes.
public enum SaveFile {
    public static func encode(_ state: GameState) throws -> Data {
        let encoder = JSONEncoder()
        // The same state always gives the same bytes.
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(state)
    }

    public static func decode(_ data: Data) throws -> GameState {
        try JSONDecoder().decode(GameState.self, from: data)
    }
}
