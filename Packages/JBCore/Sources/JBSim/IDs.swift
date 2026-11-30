// String-backed, because saves store them. As dictionary keys they are JSON object keys.

public struct RouteID: Codable, Hashable, Comparable, Sendable, CodingKeyRepresentable {
    public let value: String

    public init(_ value: String) {
        self.value = value
    }

    public init(from decoder: any Decoder) throws {
        value = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }

    public var codingKey: any CodingKey { StringKey(value) }

    public init?<T: CodingKey>(codingKey: T) {
        self.init(codingKey.stringValue)
    }

    public static func < (a: RouteID, b: RouteID) -> Bool { a.value < b.value }
}

public struct PlaneID: Codable, Hashable, Comparable, Sendable, CodingKeyRepresentable {
    public let value: String

    public init(_ value: String) {
        self.value = value
    }

    public init(from decoder: any Decoder) throws {
        value = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }

    public var codingKey: any CodingKey { StringKey(value) }

    public init?<T: CodingKey>(codingKey: T) {
        self.init(codingKey.stringValue)
    }

    /// By number, the order they were made in.
    public static func < (a: PlaneID, b: PlaneID) -> Bool { orderKey(a.value) < orderKey(b.value) }
}

public struct DesignID: Codable, Hashable, Comparable, Sendable, CodingKeyRepresentable {
    public let value: String

    public init(_ value: String) {
        self.value = value
    }

    public init(from decoder: any Decoder) throws {
        value = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }

    public var codingKey: any CodingKey { StringKey(value) }

    public init?<T: CodingKey>(codingKey: T) {
        self.init(codingKey.stringValue)
    }

    /// By number, the order they were made in.
    public static func < (a: DesignID, b: DesignID) -> Bool { orderKey(a.value) < orderKey(b.value) }
}

/// What a numbered id such as "plane-12" sorts by: its word, then its number, so plane-2 comes
/// before plane-10. The whole text settles the rest, so no two different ids are equal in order.
private func orderKey(_ value: String) -> (String, Int, String) {
    guard let dash = value.lastIndex(of: "-"), let number = Int(value[value.index(after: dash)...]) else {
        return (value, -1, value)
    }
    return (String(value[..<dash]), number, value)
}

private struct StringKey: CodingKey {
    var stringValue: String
    var intValue: Int? { nil }

    init(_ string: String) {
        stringValue = string
    }

    init?(stringValue: String) {
        self.stringValue = stringValue
    }

    init?(intValue: Int) {
        nil
    }
}
