import Foundation

/// What a name of a plane or a design may be: stored without the spaces round it, and then 1 to 24
/// characters. A design needs one, and no two designs share one, ignoring case. A plane may go
/// without ("" is unnamed), and planes may share one.
public enum Names {
    public static let length = 1...24

    public static func trimmed(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
