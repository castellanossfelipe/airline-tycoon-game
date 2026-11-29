import Foundation

/// The globe moving by itself, so frame times can be measured without a finger on it (gate G0).
/// It moves east and west only; latitude and zoom stay.
public struct GlobeSpin: Codable, Equatable, Sendable {
    private enum Path: Codable, Equatable, Sendable {
        case turn(degreesPerSecond: Double)
        case sway(degrees: Double, periodSeconds: Double)

        /// Degrees of longitude from the start, `seconds` after it.
        func offset(at seconds: Double) -> Double {
            switch self {
            case let .turn(rate): rate * seconds
            case let .sway(degrees, period): degrees * sin(2 * .pi * seconds / period)
            }
        }
    }

    private let path: Path
    private var elapsedSeconds = 0.0

    /// Round and round, the screen middle moving at `pointsPerSecond`.
    public init(turningAt pointsPerSecond: Double, from camera: GlobeCamera, in viewport: GlobeViewport) {
        path = .turn(degreesPerSecond: pointsPerSecond * Self.degreesPerPoint(camera, viewport))
    }

    /// To and fro, the screen middle going at most `widthPoints` either side of where it started.
    public init(swayingBy widthPoints: Double, everySeconds period: Double, from camera: GlobeCamera,
                in viewport: GlobeViewport) {
        path = .sway(degrees: widthPoints * Self.degreesPerPoint(camera, viewport), periodSeconds: period)
    }

    /// Moves the camera on by the next `seconds`.
    public mutating func advance(_ camera: inout GlobeCamera, by seconds: Double) {
        let before = path.offset(at: elapsedSeconds)
        elapsedSeconds += seconds
        camera.move(latDeg: 0, lonDeg: path.offset(at: elapsedSeconds) - before)
    }

    /// The longitude that moves the screen middle one point sideways.
    private static func degreesPerPoint(_ camera: GlobeCamera, _ viewport: GlobeViewport) -> Double {
        let parallelRadius = viewport.globeRadius * camera.zoom * cos(camera.centre.latDeg * .pi / 180)
        return 180 / .pi / parallelRadius
    }
}
