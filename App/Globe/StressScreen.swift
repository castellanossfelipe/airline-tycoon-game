import JBGeo
import JBWorld
import os
import SwiftUI

/// Launch with `-jbStress` to time the globe: 60 arcs and a dot for every airport (JBWorld's
/// `StressScene`), the coast and a ring, over G0's five views, 60 s each, one after another with
/// nobody touching the phone. No labels yet: T5 of S1.6 measures again with names. Works in
/// Release; without the argument the game opens as usual and none of this runs.
enum StressRun {
    static let isOn = ProcessInfo.processInfo.arguments.contains("-jbStress")
}

/// G0's five views (ADR 0002), so the numbers compare.
private enum StressView: CaseIterable {
    case whole, newYork, london, densestNorway, densestZoomSix

    var camera: GlobeCamera {
        switch self {
        case .whole: GlobeCamera(centre: LatLon(latDeg: 40, lonDeg: -40), zoom: 1)
        case .newYork: GlobeCamera(centre: LatLon(latDeg: 40.71, lonDeg: -74.01), zoom: 4)
        case .london: GlobeCamera(centre: LatLon(latDeg: 51.51, lonDeg: -0.13), zoom: 10)
        case .densestNorway: GlobeCamera(centre: LatLon(latDeg: 65, lonDeg: 10), zoom: 5.1)
        case .densestZoomSix: GlobeCamera(centre: LatLon(latDeg: 60, lonDeg: 10), zoom: 6)
        }
    }

    var name: String {
        switch self {
        case .whole: "A 1x 40N 40W"
        case .newYork: "B 4x New York"
        case .london: "C 10x London"
        case .densestNorway: "D 5.1x 65N 10E"
        case .densestZoomSix: "E 6x 60N 10E"
        }
    }
}

struct StressScreen: View {
    /// How long one run lasts, the full turn at 1x and the sway elsewhere: G0's. [tune]
    private static let runSeconds = 60.0
    private static let turnPointsPerSecond = 40.0
    private static let swayPoints = 39.0
    private static let swayPeriodSeconds = 8.0

    @State private var motion = GlobeMotion(camera: StressView.whole.camera)
    @State private var recorder = FrameRecorder()
    @State private var scene = StressScreen.makeScene()
    @State private var viewIndex = 0
    @State private var viewport: GlobeViewport?
    @State private var startedWith = ""
    @State private var reports = ""

    private let views = StressView.allCases

    var body: some View {
        GeometryReader { geometry in
            GlobeView(scene: scene, theme: .greyBox, motion: motion, recorder: recorder)
                .onAppear { start(in: geometry.size) }
        }
        .ignoresSafeArea()
        .overlay(alignment: .top) { FrameHUD(recorder: recorder, lastZoom: nil) }
        .overlay(alignment: .bottom) {
            Text(reports.isEmpty ? "waiting for the first run" : reports)
                .font(.system(size: 9).monospacedDigit())
                .foregroundStyle(.black)
                .padding(6)
                .background(.white.opacity(0.85), in: .rect(cornerRadius: 8))
                .padding(.bottom, 8)
                .allowsHitTesting(false)
        }
        .onChange(of: motion.finishedRuns) { finishRun() }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    /// Same scene every time: pairs and dot kinds follow from the airports (JBWorld `StressScene`).
    private static func makeScene() -> GlobeScene {
        let airports = Airports.bundled
        let stress = StressScene.make(airports: airports)
        let place = Dictionary(uniqueKeysWithValues: airports.map { ($0.id, $0.place) })
        var scene = GlobeScene(coastlines: Coastlines.bundled)
        scene.arcs = stress.arcs.compactMap { arc in
            guard let from = place[arc.from], let to = place[arc.to] else { return nil }
            return GlobeScene.Arc(from: from, to: to)
        }
        // Every airport drawn and named, in a mix of states and kinds, so the layout is in the timing.
        let byID = Dictionary(uniqueKeysWithValues: airports.map { ($0.id, $0) })
        scene.airports = stress.dots.enumerated().compactMap { index, dot in
            guard let airport = byID[dot.airport] else { return nil }
            let beyond = index % 5 == 0
            let kind: LabelKind = dot.kind == .selected ? .selected : beyond ? .justBeyond
                : dot.kind == .yours ? .yours : airport.tags.contains(.g) ? .gateway : .rest
            return GlobeScene.Airport(
                id: airport.id.code, position: airport.place.unitVector, city: airport.city,
                state: beyond ? .justBeyond : .charted, isYours: dot.kind == .yours, isSelected: dot.kind == .selected && index < 3,
                nameKind: kind, gapText: beyond ? "+\(100 + index) km" : nil)
        }
        // G0's ring, so the fixed cost compares. A placeholder radius, not a game number.
        scene.rings = [.init(centre: LatLon(latDeg: 40.71, lonDeg: -74.01), radiusKm: 2_500)]
        return scene
    }

    private func start(in size: CGSize) {
        // The same radius the renderer uses.
        viewport = GlobeViewport(width: size.width, height: size.height,
                                 globeRadius: max(1, min(size.width, size.height) / 2 - 8))
        // Nobody touches the phone; it must not dim or lock.
        UIApplication.shared.isIdleTimerDisabled = true
        // A moment for launch to settle before the first run.
        Task {
            try? await Task.sleep(for: .seconds(2))
            startRun()
        }
    }

    private func startRun() {
        guard let viewport else { return }
        let view = views[viewIndex]
        motion.show(view.camera)
        let spin = view.camera.zoom == 1
            ? GlobeSpin(turningAt: Self.turnPointsPerSecond, from: view.camera, in: viewport)
            : GlobeSpin(swayingBy: Self.swayPoints, everySeconds: Self.swayPeriodSeconds, from: view.camera,
                        in: viewport)
        startedWith = "thermal at start \(Phone.thermalState), Low Power Mode \(Phone.lowPowerMode ? "ON" : "off"), "
            + String(format: "brightness %.2f", Phone.brightness)
        recorder.reset()
        motion.run(spin, for: Self.runSeconds)
    }

    private func finishRun() {
        let view = views[viewIndex]
        let report = [
            "=== \(view.name), \(Date.now.formatted(date: .omitted, time: .standard))",
            Phone.summary,
            "stress scene: \(scene.arcs.count) arcs, \(scene.airports.count) dots with names, coast on, ring, grey box",
            startedWith,
            "thermal at end \(Phone.thermalState), Low Power Mode \(Phone.lowPowerMode ? "ON" : "off"), "
                + String(format: "brightness %.2f", Phone.brightness),
            LaunchTime.summary,
            recorder.runSummary(seconds: Self.runSeconds),
        ].joined(separator: "\n")
        // The latest on screen; all of them on the pasteboard and in the log.
        reports = report
        allReports += report + "\n\n"
        UIPasteboard.general.string = allReports
        Logger(subsystem: "JustBeyond", category: "stress").notice("\(report, privacy: .public)")
        guard viewIndex + 1 < views.count else {
            UIApplication.shared.isIdleTimerDisabled = false
            return
        }
        viewIndex += 1
        startRun()
    }

    @State private var allReports = ""
}
