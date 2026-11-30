import JBGeo
import JBSim
import JBWorld

let newYork = AirportID("KLGA")
let london = AirportID("EGLL")
let gander = AirportID("CYQX")

private func airport(_ id: AirportID, _ city: String, _ latDeg: Double, _ lonDeg: Double) -> Airport {
    Airport(id: id, city: city, name: city, tags: [], latDeg: latDeg, lonDeg: lonDeg, elevationFt: 0)
}

let testWorld = World(airports: [
    airport(newYork, "New York", 40.78, -73.87),
    airport(london, "London", 51.47, -0.45),
    airport(gander, "Gander", 48.94, -54.57),
])

let placeholderPlane = PlaneID("plane-1")
