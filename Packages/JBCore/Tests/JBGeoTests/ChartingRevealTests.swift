import Foundation
import Testing
import JBGeo

// Systems Detail 16.7 item 9: each newly charted city fades in over 0.3 s [tune], nearest first, all of them
// within 0.6 s [tune]; with Reduce Motion they fade together. A pure function: the shell reads the clock.

private func ids(_ count: Int) -> [String] { (0..<count).map { "C\($0)" } }

@Test(arguments: [1, 2, 5, 40])
func chartingDrawOrderIsNearestFirstWithin0_6Seconds(count: Int) {
    let steps = ChartingReveal.steps(for: ids(count), reduceMotion: false)
    #expect(steps.map(\.id) == ids(count))  // the order given is the order drawn: nearest first
    #expect(steps.first?.startS == 0)
    for (a, b) in zip(steps, steps.dropFirst()) { #expect(a.startS <= b.startS) }
    #expect(steps.allSatisfy { $0.startS + $0.durationS <= 0.6 + 1e-12 })
}

@Test func eachNewCityFadesInOver0_3Seconds() {
    for count in [1, 3, 12] {
        #expect(ChartingReveal.steps(for: ids(count), reduceMotion: false).allSatisfy { $0.durationS == 0.3 })
    }
}

@Test(arguments: [(2, 0.3), (3, 0.15), (4, 0.1), (31, 0.01)])
func fewCitiesAreSpreadSoTheLastStartsBy0_3Seconds(count: Int, gapS: Double) {
    let steps = ChartingReveal.steps(for: ids(count), reduceMotion: false)
    #expect(abs(steps[1].startS - gapS) < 1e-12)
    #expect(abs(steps[count - 1].startS - 0.3) < 1e-12)
}

@Test func reduceMotionFadesAllAtOnce() {
    for count in [1, 2, 9, 40] {
        let steps = ChartingReveal.steps(for: ids(count), reduceMotion: true)
        #expect(steps.count == count)
        #expect(steps.allSatisfy { $0.startS == 0 && $0.durationS == 0.3 })
    }
}

@Test func noNewCitiesNoReveal() {
    #expect(ChartingReveal.steps(for: [], reduceMotion: false).isEmpty)
    #expect(ChartingReveal.steps(for: [], reduceMotion: true).isEmpty)
}

@Test func aCityIsOpacityZeroBeforeItsStartAndOneAfterItsEnd() {
    let step = ChartingReveal.Step(id: "X", startS: 0.2, durationS: 0.3)
    #expect(step.opacity(at: -1) == 0)
    #expect(step.opacity(at: 0.2) == 0)
    #expect(abs(step.opacity(at: 0.35) - 0.5) < 1e-12)
    #expect(step.opacity(at: 0.5) == 1)
    #expect(step.opacity(at: 9) == 1)
}

@Test func theRevealEndsWhenTheLastCityIsFullyIn() {
    #expect(ChartingReveal.endS(of: ChartingReveal.steps(for: ids(5), reduceMotion: false)) == 0.6)
    #expect(ChartingReveal.endS(of: ChartingReveal.steps(for: ids(5), reduceMotion: true)) == 0.3)
    #expect(ChartingReveal.endS(of: []) == 0)
}
