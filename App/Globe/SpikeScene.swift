import JBGeo

/// Gate G0's views and what is drawn in them. Goes away at S0.4.

/// The five views of the G0 protocol.
enum G0View: CaseIterable {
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

    var next: G0View {
        let all = Self.allCases
        let index = all.firstIndex(of: self) ?? 0
        return all[(index + 1) % all.count]
    }
}

enum SpikeScene {
    private static let newYork = LatLon(latDeg: 40.71, lonDeg: -74.01)
    private static let london = LatLon(latDeg: 51.51, lonDeg: -0.13)

    private static let names = [
        "New York", "London", "Gander", "Shannon", "Bermuda", "Nassau", "Havana", "Montreal",
        "Chicago", "Reykjavík", "Oslo", "Stockholm", "Copenhagen", "Amsterdam", "Paris", "Lisbon",
        "Santa Maria", "Dakar", "Recife", "Natal", "Cairo", "Aden", "Bombay", "Karachi",
        "Calcutta", "Singapore", "Darwin", "Sydney", "Auckland", "Wake", "Guam", "Honolulu",
        "San Francisco", "Anchorage", "Tokyo", "Hong Kong", "Nairobi", "Salisbury", "Trondheim", "Bergen",
    ]

    /// Without stress: the New York–London arc and the ring. With it: 20 arcs and the labels too,
    /// placed for `camera` once, so call this only when a view is chosen or a switch changes.
    static func scene(stress: Bool, camera: GlobeCamera, viewport: GlobeViewport) -> GlobeScene {
        let arcs = stress
            ? StressScene.arcs.map { GlobeScene.Arc(from: $0.from, to: $0.to) }
            : [GlobeScene.Arc(from: newYork, to: london)]
        let places = stress ? StressScene.sceneLabelPlaces(for: camera, in: viewport) : []
        // The copy half way round at zoom 1 gets texts of its own, so none is drawn for free.
        let labels = places.enumerated().map { index, place in
            let name = names[index % names.count]
            return GlobeScene.Label(text: index < names.count ? name : name + " II", position: place.unitVector)
        }
        return GlobeScene(
            coastlines: Coastlines.bundled,
            arcs: arcs,
            // A placeholder radius, not a game number.
            rings: [.init(centre: newYork, radiusKm: 2_500)],
            labels: labels)
    }
}
