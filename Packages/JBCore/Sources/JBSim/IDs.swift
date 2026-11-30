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

    public static func < (a: PlaneID, b: PlaneID) -> Bool { a.value < b.value }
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

    public static func < (a: DesignID, b: DesignID) -> Bool { a.value < b.value }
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
