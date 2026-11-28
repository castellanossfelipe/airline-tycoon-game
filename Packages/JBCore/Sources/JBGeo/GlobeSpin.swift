/// The globe moving by itself, so frame times can be measured without a finger on it (gate G0).
/// It moves east and west only; latitude and zoom stay.
public struct GlobeSpin: Codable, Equatable, Sendable {
    /// Round and round, the screen middle moving at `pointsPerSecond`.
    public init(turningAt pointsPerSecond: Double, from camera: GlobeCamera, in viewport: GlobeViewport) {}

    /// To and fro, the screen middle going at most `widthPoints` either side of where it started.
    public init(swayingBy widthPoints: Double, everySeconds period: Double, from camera: GlobeCamera,
                in viewport: GlobeViewport) {}

    /// Moves the camera on by the next `seconds`.
    public mutating func advance(_ camera: inout GlobeCamera, by seconds: Double) {}
}
