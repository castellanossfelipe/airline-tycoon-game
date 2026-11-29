import JBGeo
import os
import SwiftUI

/// The globe with gate G0's switches over its bottom half. Goes away at S0.4.
struct SpikeScreen: View {
    /// How long one measuring run lasts.
    private static let runSeconds = 60.0
    /// Full turn at 1x, and the sway on the other views. [tune]
    private static let turnPointsPerSecond = 40.0
    private static let swayPoints = 39.0
    private static let swayPeriodSeconds = 8.0

    @State private var view = G0View.whole
    @State private var motion = GlobeMotion(camera: G0View.whole.camera)
    @State private var recorder = FrameRecorder()
    @State private var viewport: GlobeViewport?
    @State private var scene = GlobeScene(coastlines: Coastlines.bundled)
    @State private var theme = GlobeTheme.greyBox
    @State private var stress = true
    @State private var coastOn = true
    @State private var showsHUD = false
    /// What was true when the run under way started.
    @State private var runStart: String?
    /// The reports of the runs, kept over a restart of the app, so that none is lost between views.
    @AppStorage("g0Reports") private var reports = ""

    var body: some View {
        GlobeView(scene: scene, theme: theme, motion: motion, recorder: recorder) { new in
            viewport = new
            rebuild()
        }
        .overlay(alignment: .top) {
            if showsHUD {
                FrameHUD(recorder: recorder, lastZoom: motion.lastZoom)
            }
        }
        .overlay(alignment: .bottom) { controls }
        .onChange(of: motion.finishedRuns) { finishRun() }
        .onChange(of: motion.isRunning) { _, running in
            if !running { UIApplication.shared.isIdleTimerDisabled = false }
        }
    }

    private var controls: some View {
        VStack(spacing: 8) {
            Text(status)
                .font(.footnote.monospacedDigit())
            HStack {
                Button("View") { choose(view.next) }
                Button(motion.isRunning ? "Stop" : "Run 60 s") { motion.isRunning ? motion.stopRun() : startRun() }
                Button("Theme") { theme = theme == .greyBox ? .paper : .greyBox }
            }
            HStack {
                Button(stress ? "Stress on" : "Stress off") {
                    stress.toggle()
                    rebuild()
                }
                Button(coastOn ? "Coast on" : "Coast off") {
                    coastOn.toggle()
                    rebuild()
                }
                Button(showsHUD ? "HUD on" : "HUD off") { showsHUD.toggle() }
            }
            HStack {
                Button("Copy reports") { UIPasteboard.general.string = reports }
                Button("Clear reports") { reports = "" }
            }
            .disabled(reports.isEmpty)
        }
        .buttonStyle(.bordered)
        .foregroundStyle(.black)
        .padding(10)
        .background(.white.opacity(0.85), in: .rect(cornerRadius: 12))
        .padding(.bottom, 24)
    }

    private var status: String {
        let runs = reports.components(separatedBy: "=== ").count - 1
        return "\(view.name) · \(motion.isRunning ? "running" : "still") · \(runs) reports"
    }

    private func choose(_ new: G0View) {
        view = new
        motion.show(new.camera)
        rebuild()
    }

    /// The labels are placed for the view chosen, so a switch of view places them again.
    private func rebuild() {
        guard let viewport else { return }
        var new = SpikeScene.scene(stress: stress, camera: view.camera, viewport: viewport)
        new.showsCoast = coastOn
        scene = new
        recorder.reset()
    }

    private func startRun() {
        guard let viewport else { return }
        // Always from the view itself, wherever a finger has left the globe.
        let camera = view.camera
        motion.show(camera)
        let spin = camera.zoom == 1
            ? GlobeSpin(turningAt: Self.turnPointsPerSecond, from: camera, in: viewport)
            : GlobeSpin(swayingBy: Self.swayPoints, everySeconds: Self.swayPeriodSeconds, from: camera,
                        in: viewport)
        runStart = "thermal at start \(Phone.thermalState), Low Power Mode \(Phone.lowPowerMode ? "ON" : "off"), "
            + String(format: "brightness %.2f", Phone.brightness)
        // Nobody touches the phone for a minute; it must not dim or lock.
        UIApplication.shared.isIdleTimerDisabled = true
        recorder.reset()
        motion.run(spin, for: Self.runSeconds)
    }

    private func finishRun() {
        let report = [
            "=== \(view.name), \(Date.now.formatted(date: .omitted, time: .standard))",
            Phone.summary,
            "stress \(stress ? "on" : "off"), coast \(coastOn ? "on" : "off"), HUD \(showsHUD ? "on" : "off"), \(theme.name)",
            runStart ?? "no start recorded",
            "thermal at end \(Phone.thermalState), Low Power Mode \(Phone.lowPowerMode ? "ON" : "off"), "
                + String(format: "brightness %.2f", Phone.brightness),
            LaunchTime.summary,
            recorder.runSummary(seconds: Self.runSeconds),
        ].joined(separator: "\n")
        reports += report + "\n\n"
        Logger(subsystem: "JustBeyond", category: "g0").notice("\(report, privacy: .public)")
    }
}
