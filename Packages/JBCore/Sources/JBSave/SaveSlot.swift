import Foundation
import JBSim

/// What came of loading `save.json`, and so what the shell may do with the file.
public enum SaveSlot: Equatable, Sendable {
    /// There was no file.
    case new(GameState)
    case loaded(GameState)
    /// There is a file this build cannot load. It stays as it is.
    case refused(SaveError)

    /// `contents` is nil only when there is no file. A file that exists but cannot be read is
    /// `refused`, never nil.
    public init(contents: Data?) {
        guard let contents else {
            self = .new(.newGame())
            return
        }
        do {
            self = .loaded(try SaveFile.decode(contents))
        } catch {
            self = .refused(error as? SaveError ?? .unreadable(String(describing: error)))
        }
    }

    public var state: GameState? {
        switch self {
        case let .new(state), let .loaded(state): state
        case .refused: nil
        }
    }

    public var mayWrite: Bool { state != nil }
}
