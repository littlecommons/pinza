import Foundation

/// The one way items become JSON, in storage and in exported files.
public enum JSON {
    public static func encoder(pretty: Bool = false) -> JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = pretty ? [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes] : [.sortedKeys, .withoutEscapingSlashes]
        e.dateEncodingStrategy = .custom { date, encoder in
            var c = encoder.singleValueContainer()
            try c.encode(string(date))
        }
        return e
    }

    public static func decoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let c = try decoder.singleValueContainer()
            let text = try c.decode(String.self)
            guard let date = date(text) else {
                throw DecodingError.dataCorruptedError(in: c, debugDescription: "not a date and time: \(text)")
            }
            return date
        }
        return d
    }

    /// To the millisecond. The formatter cuts instead of rounding, so without the nudge every save would lose one.
    public static func string(_ date: Date) -> String {
        Date(timeIntervalSince1970: (date.timeIntervalSince1970 * 1000).rounded() / 1000 + 0.0002).formatted(.iso8601.year().month().day().time(includingFractionalSeconds: true).timeZone(separator: .omitted))
    }

    /// Accepts times with or without fractions, and a plain day.
    public static func date(_ text: String) -> Date? {
        if let d = try? Date(text, strategy: .iso8601.year().month().day().time(includingFractionalSeconds: true)) { return d }
        if let d = try? Date(text, strategy: .iso8601) { return d }
        return Day(text)?.date
    }
}

// Lists and switches may be missing from a file or from an older version of the app: they then
// mean "none" and "no". Synthesized Codable code in this module picks these overloads up.
extension KeyedDecodingContainer {
    func decode<T: Decodable>(_ type: [T].Type, forKey key: Key) throws -> [T] { try decodeIfPresent(type, forKey: key) ?? [] }
    func decode(_ type: Bool.Type, forKey key: Key) throws -> Bool { try decodeIfPresent(type, forKey: key) ?? false }
}

extension KeyedEncodingContainer {
    mutating func encode<T: Encodable>(_ value: [T], forKey key: Key) throws { if !value.isEmpty { try encodeIfPresent(value, forKey: key) } }
    mutating func encode(_ value: Bool, forKey key: Key) throws { if value { try encodeIfPresent(value, forKey: key) } }
}

/// A calendar day without a time, written 2026-12-29. Clothes are worn on a day, not at a moment.
public struct Day: Codable, Hashable, Comparable, Sendable, CustomStringConvertible {
    public var year, month, day: Int

    public init(year: Int, month: Int, day: Int) { (self.year, self.month, self.day) = (year, month, day) }

    public init(_ date: Date, calendar: Calendar = .current) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let c = gregorian.dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year ?? 2000, month: c.month ?? 1, day: c.day ?? 1)
    }

    public init?(_ text: String) {
        let parts = text.prefix(10).split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]),
              (1...12).contains(m), (1...31).contains(d) else { return nil }
        self.init(year: y, month: m, day: d)
        guard Self.utc.dateComponents([.month, .day], from: noonUTC) == DateComponents(month: m, day: d) else { return nil }
    }

    public static var today: Day { Day(.now) }

    public var description: String {
        func two(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        return "\(String(repeating: "0", count: max(0, 4 - "\(year)".count)))\(year)-\(two(month))-\(two(day))"
    }

    /// Noon on that day where the person is, for date pickers and formatting.
    public var date: Date {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = .current
        return gregorian.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .now
    }

    private static let utc: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = .gmt; return c }()
    private var noonUTC: Date { Self.utc.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .distantPast }

    public func days(until other: Day) -> Int { Int((other.noonUTC.timeIntervalSince(noonUTC) / 86400).rounded()) }
    public func adding(days: Int) -> Day { Day(noonUTC.addingTimeInterval(Double(days) * 86400), calendar: Self.utc) }

    public static func < (a: Day, b: Day) -> Bool { (a.year, a.month, a.day) < (b.year, b.month, b.day) }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.singleValueContainer()
        let text = try c.decode(String.self)
        guard let day = Day(text) else { throw DecodingError.dataCorruptedError(in: c, debugDescription: "not a day: \(text)") }
        self = day
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(description)
    }
}
