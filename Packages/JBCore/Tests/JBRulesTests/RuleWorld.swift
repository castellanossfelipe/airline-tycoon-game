import Foundation
import JBGeo
import JBRules
import JBWorld
import Testing

/// A built file in `App/Resources/World`, as the app bundles it.
func builtFile(_ name: String) throws -> Data {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBRulesTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()
    return try Data(contentsOf: root.appendingPathComponent("App/Resources/World/\(name)"))
}

/// A design with just the numbers the route rules read.
func stats(rangeKm: Double = 1_500, cruiseKmh: Double = 270, runwayNeedM: Double = 1_000) -> DesignStats {
    DesignStats(rangeKm: rangeKm, cruiseKmh: cruiseKmh, runwayNeedM: runwayNeedM, seats: 21,
                priceDollars: 120_000, fuelCost: 1)
}

/// A made-up airport.
func field(_ code: String = "AAAA", lat: Double = 0, lon: Double = 0, elevationFt: Int = 0,
           runwayM: Double = 2_000, hot: Bool = false) -> Airport {
    Airport(id: AirportID(code), city: code, name: code, tags: [], latDeg: lat, lonDeg: lon,
            elevationFt: elevationFt, baseRunwayM: runwayM, hot: hot)
}

/// The same wind everywhere; positive blows east.
func uniformWind(eastKmh: Double = 0) throws -> WindGrid {
    try #require(WindGrid(columns: 1, rows: 1, cells: [Wind(eastKmh: eastKmh, northKmh: 0)]))
}
