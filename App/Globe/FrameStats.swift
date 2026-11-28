import JBGeo
import os
import SwiftUI

/// Spike measuring for gate G0. Untested by agreement; goes away at S0.4.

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

    var summary: String {
        let centre = camera.centre
        return String(format: "%d points  zoom %.2f\n%d fading in %d strokes\ncentre %.1f°%@ %.1f°%@",
                      coastPoints, camera.zoom, fadingPoints, fadePasses,
                      abs(centre.latDeg), centre.latDeg < 0 ? "S" : "N",
                      abs(centre.lonDeg), centre.lonDeg < 0 ? "W" : "E")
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

/// Keeps the draw times of the latest frames. Deliberately not observable: writing to it while
/// drawing must not cause another draw.
final class FrameRecorder {
    /// 60 s of drawing at 60 frames a second.
    private let capacity = 3_600
    private let clock = ContinuousClock()
    private var frames: [(end: ContinuousClock.Instant, ms: Double)] = []
    private(set) var lastDrawn: DrawnView?

    func time(_ draw: () -> DrawnView) {
        let start = clock.now
        lastDrawn = draw()
        let end = clock.now
        LaunchTime.globeDrawn()
        frames.append((end, (end - start) / .milliseconds(1)))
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
