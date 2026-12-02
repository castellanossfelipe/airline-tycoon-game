/// How the route cards write their numbers.
enum CardFormat {
    /// A flight hour read as an hour, to the nearest minute.
    static func time(_ blockTime: FlightHours?) -> String {
        guard let blockTime, blockTime.value.isFinite, blockTime.value < 1e6 else { return "—" }
        let minutes = Int((blockTime.value * 60).rounded())
        return minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h \(minutes % 60) min"
    }

    /// A whole number with commas between the thousands.
    static func grouped(_ value: Double) -> String {
        var digits = String(Int(min(max(value, 0), 1e15)))
        var index = digits.count - 3
        while index > 0 {
            digits.insert(",", at: digits.index(digits.startIndex, offsetBy: index))
            index -= 3
        }
        return digits
    }
}
