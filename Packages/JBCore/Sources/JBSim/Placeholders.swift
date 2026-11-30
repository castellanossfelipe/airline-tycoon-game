/// Placeholder numbers for the walking skeleton (S0.4). None of them is a game number yet:
/// real economics and plane types replace them.
public enum Placeholders {
    /// Placeholder start cash. [tune]
    public static let startCash = Money(100_000)
    /// Placeholder profit per flight hour, while at least one route exists. [tune]
    public static let profitPerFh = Money(50)
    /// Placeholder ground speed of the one plane. [tune]
    public static let planeSpeedKmh = 270.0
}
