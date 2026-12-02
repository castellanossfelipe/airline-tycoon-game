import JBRules
import JBWorld
import Testing

// Systems Detail 4.2.

@Test func aRunwayAsLongAsTheNeedOrLongerGivesTheFullRange() {
    #expect(RunwayFactor.at(field(runwayM: 2_000), for: stats()) == .full)
}

@Test func aShorterRunwayGivesItsRatioAsTheFactor() {
    #expect(RunwayFactor.at(field(runwayM: 850), for: stats()) == .lighter(0.85))
}

@Test(arguments: [
    (1_000.0, RunwayFactor.full),
    (999, .lighter(0.999)),
    (700, .lighter(0.7)),
    (699, .unusable),
])
func theRunwayFactorChangesAtOneAndAtSevenTenths(runwayM: Double, expected: RunwayFactor) {
    #expect(RunwayFactor.at(field(runwayM: runwayM), for: stats()) == expected)
}

@Test func elevationAddsSixPercentOfNeedPerThousandFeet() {
    #expect(abs(RunwayFactor.needM(of: stats(), at: field(elevationFt: 5_000)) - 1_300) < 1e-9)
}

@Test func aHotAirportNeedsFifteenPercentMoreAndHotStacksWithHigh() {
    #expect(abs(RunwayFactor.needM(of: stats(), at: field(hot: true)) - 1_150) < 1e-9)
    #expect(abs(RunwayFactor.needM(of: stats(), at: field(elevationFt: 5_000, hot: true)) - 1_495) < 1e-9)
}

private func builtStats(_ spec: PlaneSpec) throws -> DesignStats {
    try #require(DesignRules.stats(of: spec, in: PlanesFile.decode(builtFile("planes_era3.json"))))
}

@Test func aDakotaCannotUseASixHundredMetreStrip() throws {
    #expect(try RunwayFactor.at(field(runwayM: 600), for: builtStats(.startingDakota)) == .unusable)
}

@Test func longSpanWingsMakeAFieldThatJustTookTheSkymasterTakeOffLighter() throws {
    let strip = field(runwayM: 1_600)
    let skymaster = PlaneTypeID("skymaster")
    #expect(try RunwayFactor.at(strip, for: builtStats(PlaneSpec(type: skymaster))) == .full)
    let longSpan = try builtStats(PlaneSpec(type: skymaster, wings: PartID("long-span")))
    guard case let .lighter(factor) = RunwayFactor.at(strip, for: longSpan) else {
        Issue.record("not lighter")
        return
    }
    #expect(abs(factor - 1 / 1.15) < 1e-9)
}
