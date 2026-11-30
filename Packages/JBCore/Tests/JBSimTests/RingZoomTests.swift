import Foundation
import JBGeo
import JBRules
import JBSim
import JBWorld
import Testing

private func wind() throws -> WindGrid {
    let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // JBSimTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // JBCore
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()
    return try WindFile.decode(Data(contentsOf: root.appendingPathComponent("App/Resources/World/wind.bin")))
}

/// The globe's radius at zoom 1 is half the view's shorter side, so a ring fits if the sine of its
/// angle times the zoom is under 1.
@Test(arguments: ["dakota", "skymaster"])
func theRingZoomHoldsEveryRingOfTheTypeSoPartsShowOnTheRing(type: String) throws {
    let world = try planeWorld()
    let wind = try wind()
    var workshop = Workshop(airport: gander)
    workshop.choose(type: PlaneTypeID(type), in: world)
    let zoom = workshop.ringZoom(in: world)
    #expect(GlobeCamera.zoomRange.contains(zoom))
    for wings in ["standard", "long-span", "short-field"] {
        for engines in ["standard", "power", "economy"] {
            for tanks in ["standard", "extra", "ferry"] {
                workshop.choose(PartID(wings), for: .wings, in: world)
                workshop.choose(PartID(engines), for: .engines, in: world)
                workshop.choose(PartID(tanks), for: .tanks, in: world)
                // The view stays put while the parts change.
                #expect(workshop.ringZoom(in: world) == zoom)
                workshop.updateRing(in: world, wind: wind)
                let longest = try #require(workshop.ringKm.max())
                #expect(sin(longest / Earth.radiusKm) * zoom < 0.95)
            }
        }
    }
}

@Test func aShorterTypeIsSeenCloser() throws {
    let world = try planeWorld()
    var workshop = Workshop(airport: gander)
    let dakota = workshop.ringZoom(in: world)
    workshop.choose(type: PlaneTypeID("skymaster"), in: world)
    #expect(dakota > workshop.ringZoom(in: world))
}
