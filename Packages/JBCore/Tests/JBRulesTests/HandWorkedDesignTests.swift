import Foundation
import JBRules
import JBWorld
import Testing

/// The four example designs, worked by hand from Systems Detail 3.1 and 3.2 by someone who had not
/// seen `DesignRules` or its tests (#40). Never edit these numbers to suit the code.
private let handWorked: [(String, PlaneSpec, Double, Double, Int, Double, Double)] = [
    ("Dakota, long-span wings, extra tanks",
     PlaneSpec(type: PlaneTypeID("dakota"), wings: PartID("long-span"), tanks: PartID("extra")),
     1_814.4, 270, 18, 129_780, 1_150),
    ("Skymaster, extra tanks",
     PlaneSpec(type: PlaneTypeID("skymaster"), tanks: PartID("extra")),
     3_808, 360, 39, 927_000, 1_600),
    ("Dakota, ferry tanks",
     PlaneSpec(type: PlaneTypeID("dakota"), tanks: PartID("ferry")),
     1_875, 270, 15, 126_000, 1_000),
    ("Dakota, long-span wings, economy engines, ferry tanks",
     PlaneSpec(type: PlaneTypeID("dakota"), wings: PartID("long-span"), engines: PartID("economy"),
               tanks: PartID("ferry")),
     2_146.5, 256.5, 15, 132_300, 1_150),
]

@Test(arguments: handWorked)
func theCoreAgreesWithTheHandWorkedDesign(name: String, spec: PlaneSpec, rangeKm: Double, cruiseKmh: Double,
                                          seats: Int, priceDollars: Double, runwayNeedM: Double) throws {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBRulesTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()
    let catalog = try PlanesFile.decode(Data(contentsOf: root.appendingPathComponent(
        "App/Resources/World/planes_era3.json")))
    let stats = try #require(DesignRules.stats(of: spec, in: catalog))
    #expect(abs(stats.rangeKm - rangeKm) < 1e-9)
    #expect(abs(stats.cruiseKmh - cruiseKmh) < 1e-9)
    #expect(stats.seats == seats)
    #expect(stats.priceDollars == priceDollars)
    #expect(abs(stats.runwayNeedM - runwayNeedM) < 1e-9)
}
