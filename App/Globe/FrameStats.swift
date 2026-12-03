import JBGeo
import os
import SwiftUI

/// Draw-time measuring, from gate G0. Untested by agreement; S1.6 measures with it again.

/// Nearest-rank percentile: the smallest sample that at least `percent`% of the samples do not
/// exceed, that is, number ceil(percent / 100 × count), counting from 1. No interpolation, so the
/// median of an even count is the lower of the two middle samples. `sorted` is in ascending order.
nonisolated func percentile(_ percent: Double, of sorted: [Double]) -> Double? {
    guard !sorted.isEmpty else { return nil }
    let rank = Int((percent * Double(sorted.count) / 100).rounded(.up))
    return sorted[min(max(rank, 1), sorted.count) - 1]
}

/// What one frame drew.
struct DrawnView {
    var coastPoints: Int
    /// Of `coastPoints`, those of islands fading in, and the strokes it took to draw them.
    var fadingPoints: Int
    var fadePasses: Int
    var camera: GlobeCamera
    /// Choosing the coast to draw: detail, fade and culling.
    var chooseMs: Double
    /// Culling the labels and drawing those left, of `labelPlaces` (80 at zoom 1, where half are
    /// round the back).
    var labelMs: Double
    var labelsDrawn: Int
    var labelPlaces: Int

    var summary: String {
        let centre = camera.centre
        return String(format: "%d points  zoom %.2f\n%d fading in %d strokes\ncentre %.1f°%@ %.1f°%@\n%d labels of %d places",
                      coastPoints, camera.zoom, fadingPoints, fadePasses,
                      abs(centre.latDeg), centre.latDeg < 0 ? "S" : "N",
                      abs(centre.lonDeg), centre.lonDeg < 0 ? "W" : "E",
                      labelsDrawn, labelPlaces)
    }
}

/// How long it took from the start of the process to the first globe draw.
enum LaunchTime {
    /// iOS may start the process well before the tap; the time then says nothing.
    static let isPrewarmed = ProcessInfo.processInfo.environment["ActivePrewarm"] == "1"

    private(set) static var seconds: Double?

    static var summary: String {
        guard let seconds else { return "launch not measured" }
        return String(format: "launch %.2f s", seconds) + (isPrewarmed ? " (prewarmed: ignore)" : "")
    }

    /// Call after each globe draw; only the first counts.
    static func globeDrawn() {
        guard seconds == nil, let started = processStart else { return }
        seconds = Date().timeIntervalSince(started)
        Logger(subsystem: "JustBeyond", category: "launch").notice("first globe draw: \(summary, privacy: .public)")
    }

    private static var processStart: Date? {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var name = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
        guard sysctl(&name, u_int(name.count), &info, &size, nil, 0) == 0 else { return nil }
        let start = info.kp_proc.p_un.__p_starttime
        return Date(timeIntervalSince1970: Double(start.tv_sec) + Double(start.tv_usec) / 1_000_000)
    }
}

#if DEBUG
private let buildType = "Debug"
#else
private let buildType = "Release"
#endif

/// What the G0 protocol records about the phone itself.
enum Phone {
    private static var screen: UIScreen? {
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen
    }

    /// Such as "iPhone14,5", which is an iPhone 13.
    static var model: String {
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: info.machine) { bytes in
            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        }
    }

    static var system: String { "iOS \(UIDevice.current.systemVersion)" }
    static var maxFramesPerSecond: Int { screen?.maximumFramesPerSecond ?? 0 }
    static var brightness: Double { Double(screen?.brightness ?? -1) }
    static var lowPowerMode: Bool { ProcessInfo.processInfo.isLowPowerModeEnabled }

    static var thermalState: String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: "nominal"
        case .fair: "fair"
        case .serious: "serious"
        case .critical: "critical"
        @unknown default: "unknown"
        }
    }

    static var summary: String {
        "\(buildType) build, \(model), \(system), \(maxFramesPerSecond) Hz"
    }
}

/// Keeps the draw times of the latest frames. Deliberately not observable: writing to it while
/// drawing must not cause another draw.
final class FrameRecorder {
    /// More than the 60 s of a run at 60 frames a second.
    private let capacity = 4_000
    private let clock = ContinuousClock()
    private var frames: [(end: ContinuousClock.Instant, ms: Double, drawn: DrawnView)] = []
    private(set) var lastDrawn: DrawnView?

    func time(_ draw: () -> DrawnView) {
        let start = clock.now
        let drawn = draw()
        let end = clock.now
        lastDrawn = drawn
        LaunchTime.globeDrawn()
        frames.append((end, (end - start) / .milliseconds(1), drawn))
        if frames.count > capacity { frames.removeFirst(frames.count - capacity) }
    }

    func reset() {
        frames.removeAll()
    }

    /// The average and p95 of the latest 120 frames.
    var recentSummary: String {
        let recent = frames.suffix(120).map(\.ms)
        guard let p95 = percentile(95, of: recent.sorted()) else { return "no frames yet" }
        let average = recent.reduce(0, +) / Double(recent.count)
        return String(format: "last %d: avg %.2f  p95 %.2f ms", recent.count, average, p95)
    }

    var summary: String {
        let sorted = frames.map(\.ms).sorted()
        guard let median = percentile(50, of: sorted),
              let p95 = percentile(95, of: sorted),
              let max = sorted.last
        else { return "no frames yet" }
        let second = clock.now - .seconds(1)
        let fps = frames.reversed().prefix { $0.end > second }.count
        return String(format: "all %d: median %.2f  p95 %.2f  max %.2f ms  %d fps",
                      sorted.count, median, p95, max, fps)
    }

    /// Everything the frames since the last reset say, for the report of a run of `seconds`.
    func runSummary(seconds: Double) -> String {
        func spread(_ values: [Double]) -> String {
            let sorted = values.sorted()
            guard let median = percentile(50, of: sorted), let p95 = percentile(95, of: sorted),
                  let max = sorted.last
            else { return "no frames" }
            return String(format: "median %.2f  p95 %.2f  max %.2f ms", median, p95, max)
        }
        func range(_ values: [Int]) -> String {
            "\(values.min() ?? 0) to \(values.max() ?? 0)"
        }
        // A stall is a draw over 100 ms, or 100 ms between two frames ending (ADR 0002, open item 1).
        let slowDraws = frames.filter { $0.ms > 100 }.count
        let gaps = zip(frames, frames.dropFirst()).filter { ($1.end - $0.end) > .milliseconds(100) }.count
        return [
            String(format: "%d frames, %.1f a second", frames.count, Double(frames.count) / seconds),
            "draw: \(spread(frames.map(\.ms)))",
            "stalls over 100 ms: \(slowDraws) slow draws, \(gaps) gaps",
            "coast choice: \(spread(frames.map(\.drawn.chooseMs)))",
            "labels: \(spread(frames.map(\.drawn.labelMs)))",
            "coast points \(range(frames.map(\.drawn.coastPoints)))",
            "labels drawn \(range(frames.map(\.drawn.labelsDrawn))) of \(frames.last?.drawn.labelPlaces ?? 0) places",
        ].joined(separator: "\n")
    }
}

/// Draw times, refreshed twice a second. Tap to start a new measurement.
struct FrameHUD: View {
    let recorder: FrameRecorder
    var lastZoom: LastZoom?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { _ in
            Text([
                "\(buildType) build  \(LaunchTime.summary)",
                recorder.recentSummary,
                recorder.lastDrawn?.summary ?? "nothing drawn yet",
                recorder.summary,
                lastZoom?.summary ?? "no zoom yet",
            ].joined(separator: "\n"))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.black)
                .padding(8)
                .background(.white.opacity(0.85), in: .rect(cornerRadius: 8))
                .onTapGesture { recorder.reset() }
        }
    }
}
