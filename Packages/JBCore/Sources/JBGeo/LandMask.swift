public struct LandMask: Codable, Equatable, Sendable {
    public let columns: Int
    public let rows: Int

    public init?(columns: Int, rows: Int, bits: [UInt8]) {
        return nil
    }

    public func isLand(_ place: LatLon) -> Bool {
        false
    }
}
