import Foundation

public enum Season: String, Codable, CaseIterable, Sendable { case spring, summer, autumn, winter }

/// What the label inside says. Everything may be unknown.
public struct Care: Codable, Hashable, Sendable {
    public enum Wash: String, Codable, CaseIterable, Sendable { case cold, w30, w40, w60, w90, hand, no
        public var name: String { switch self { case .cold: "cold"; case .w30: "30°"; case .w40: "40°"; case .w60: "60°"; case .w90: "90°"; case .hand: "by hand"; case .no: "don't wash" } }
        public var degrees: Int? { switch self { case .cold: 20; case .w30: 30; case .w40: 40; case .w60: 60; case .w90: 90; default: nil } } }
    public enum Dry: String, Codable, CaseIterable, Sendable { case tumble, line, flat, noTumble
        public var name: String { switch self { case .tumble: "tumble dry"; case .line: "hang to dry"; case .flat: "dry flat"; case .noTumble: "no tumble drying" } } }
    public enum Iron: String, Codable, CaseIterable, Sendable { case low, medium, high, no
        public var name: String { switch self { case .low: "cool iron"; case .medium: "warm iron"; case .high: "hot iron"; case .no: "don't iron" } } }
    public enum Bleach: String, Codable, CaseIterable, Sendable { case yes, no; public var name: String { self == .yes ? "bleach is fine" : "don't bleach" } }
    public enum Clean: String, Codable, CaseIterable, Sendable { case yes, no; public var name: String { self == .yes ? "dry clean" : "don't dry clean" } }
    public var wash: Wash?, dry: Dry?, iron: Iron?, bleach: Bleach?, clean: Clean?
    public init(wash: Wash? = nil, dry: Dry? = nil, iron: Iron? = nil, bleach: Bleach? = nil, clean: Clean? = nil) { self.wash = wash; self.dry = dry; self.iron = iron; self.bleach = bleach; self.clean = clean }
    public var isEmpty: Bool { self == Care() }
    public var names: [String] { [wash?.name, dry?.name, iron?.name, bleach?.name, clean?.name].compactMap { $0 } }
}

public struct Photo: Codable, Hashable, Sendable {
    /// The whole picture, made smaller and without its place.
    public var original: UUID
    /// Only the piece, when it could be cut out. The same as the original when that came with a see-through background.
    public var cutout: UUID?
    public var usesCutout: Bool
    /// Width over height of each, so that a page is laid out before the pictures are read.
    public var aspect: Double?, cutoutAspect: Double?
    public init(original: UUID, cutout: UUID? = nil, usesCutout: Bool = true, aspect: Double? = nil, cutoutAspect: Double? = nil) { self.original = original; self.cutout = cutout; self.usesCutout = usesCutout; self.aspect = aspect; self.cutoutAspect = cutoutAspect }
    public var shownAspect: Double { (isCut ? cutoutAspect : aspect) ?? 0.8 }
    public var shown: UUID { usesCutout ? cutout ?? original : original }
    public var isCut: Bool { usesCutout && cutout != nil }
    public var pictures: [UUID] { cutout == original ? [original] : [original, cutout].compactMap { $0 } }
    /// Whether there are two pictures to choose from.
    public var hasBoth: Bool { cutout != nil && cutout != original }
}

public struct Loan: Codable, Hashable, Sendable { public var to: String; public var since: Day; public init(to: String, since: Day = .today) { self.to = to; self.since = since } }

public struct Leaving: Codable, Hashable, Sendable {
    public enum How: String, Codable, CaseIterable, Sendable { case given, sold, wornOut, lost
        public var name: String { switch self { case .given: "given away"; case .sold: "sold"; case .wornOut: "worn out"; case .lost: "lost" } } }
    public var how: How, day: Day, to: String?, price: Double?
    public init(how: How, day: Day = .today, to: String? = nil, price: Double? = nil) { self.how = how; self.day = day; self.to = to; self.price = price }
}

/// One thing in the closet. Only its kind is needed.
public struct Piece: Item {
    public static let kind = ItemKind.piece
    public var id = UUID(), created = Date.now, updated = Date.now
    public var type: Kind
    public var cut: Cut
    public var pattern: Pattern
    /// The main color first, then what the pattern or the trim uses.
    public var colors: [Tint]
    /// What was made in the editor since 1.0 (3). Without it, the drawing is the old one, exactly as it was.
    public var design: Design?
    public var photo: Photo?
    /// The drawing is always there. This says which of the two hangs in the closet.
    public var showsPhoto = false
    public var name: String?, brand: String?, size: String?, material: String?, place: String?, notes: String?
    public var seasons: [Season] = []
    public var price: Double?
    public var bought: Day?
    public var care = Care()
    /// How many that are all alike, such as seven pairs of the same socks.
    public var count: Int?
    /// Wears before a wash. nil is what's usual for the kind, 0 is never counted.
    public var washAfter: Int?
    /// About how often it was worn before the app knew it.
    public var wornBefore: Int?
    public var isFavorite = false
    public var basket: Date?
    public var lent: Loan?
    public var gone: Leaving?

    public init(_ type: Kind, colors: [Tint]? = nil, cut: Cut? = nil, pattern: Pattern = .plain, name: String? = nil, created: Date = .now) {
        self.type = type; self.cut = (cut ?? type.usualCut).fitted(to: type); self.pattern = pattern; self.colors = colors ?? [type.usualColor]; self.name = name; self.created = created; updated = created
    }
    public var color: Tint { colors.first ?? type.usualColor }
    /// The color of the pattern. When nobody chose one, something that shows.
    public var second: Tint { colors.count > 1 ? colors[1] : color.lightness > 55 ? .named("navy") : .named("cream") }
    public var copies: Int { max(count ?? 1, 1) }
    /// Its own name, or what it is: "navy jumper", "white striped t-shirt".
    public var title: String { if let name, !name.isEmpty { name } else { [color.name, design.map { $0.paint.weave.word } ?? pattern.word, design?.name ?? type.name].compactMap { $0 }.joined(separator: " ") } }
    public var pictures: [UUID] { photo?.pictures ?? [] }
    /// Another kind, keeping what still makes sense.
    public mutating func become(_ k: Kind) { guard k != type else { return }; type = k; design = nil; cut = cut.fitted(to: k); if !k.patterns.contains(pattern) { pattern = .plain } }
}

public struct Outfit: Item {
    public static let kind = ItemKind.outfit
    public var id = UUID(), created = Date.now, updated = Date.now
    public var name: String?
    public var pieces: [UUID]
    public init(name: String? = nil, pieces: [UUID]) { self.name = name; self.pieces = pieces }
}

/// What was worn on one day.
public struct DayLog: Item {
    public static let kind = ItemKind.day
    /// `at` is when it was written down. It tells whether something was worn before or after a wash on the same day.
    public struct Worn: Codable, Hashable, Sendable { public var piece: UUID; public var at: Date; public init(piece: UUID, at: Date = .now) { self.piece = piece; self.at = at } }
    public var id = UUID(), created = Date.now, updated = Date.now
    public var day: Day
    public var worn: [Worn] = []
    public var note: String?
    public init(day: Day, worn: [Worn] = [], note: String? = nil) { self.day = day; self.worn = worn; self.note = note }
    public var pieces: [UUID] { worn.map(\.piece) }
    public var isEmpty: Bool { worn.isEmpty && (note ?? "").isEmpty }
}

public struct Wash: Item {
    public static let kind = ItemKind.wash
    public enum Method: String, Codable, CaseIterable, Sendable { case machine, hand, dryClean, aired
        public var name: String { switch self { case .machine: "machine"; case .hand: "by hand"; case .dryClean: "dry cleaning"; case .aired: "aired" } } }
    /// `back` is when it returned to the closet. Until then it is in the wash.
    public struct Entry: Codable, Hashable, Sendable { public var piece: UUID; public var back: Date?; public init(piece: UUID, back: Date? = nil) { self.piece = piece; self.back = back } }
    public var id = UUID(), created = Date.now, updated = Date.now
    public var started: Date
    public var method: Method
    public var degrees: Int?
    public var name: String?
    public var entries: [Entry]
    public init(started: Date = .now, method: Method = .machine, degrees: Int? = nil, name: String? = nil, entries: [Entry]) { self.started = started; self.method = method; self.degrees = degrees; self.name = name; self.entries = entries }
    public var isOver: Bool { entries.allSatisfy { $0.back != nil } }
    public var pieces: [UUID] { entries.map(\.piece) }
}

public struct Trip: Item {
    public static let kind = ItemKind.trip
    public struct Packed: Codable, Hashable, Sendable { public var piece: UUID; public var isPacked: Bool; public init(piece: UUID, isPacked: Bool = false) { self.piece = piece; self.isPacked = isPacked } }
    public struct Extra: Codable, Hashable, Identifiable, Sendable { public var id = UUID(); public var text: String; public var isPacked: Bool; public init(_ text: String, isPacked: Bool = false) { self.text = text; self.isPacked = isPacked } }
    public var id = UUID(), created = Date.now, updated = Date.now
    public var name: String
    public var from: Day?, to: Day?
    public var pieces: [Packed] = []
    public var extras: [Extra] = []
    public init(name: String, from: Day? = nil, to: Day? = nil) { self.name = name; self.from = from; self.to = to }
    public var days: Int? { if let from, let to { max(from.days(until: to) + 1, 1) } else { nil } }
    public var packed: Int { pieces.count { $0.isPacked } + extras.count { $0.isPacked } }
    public var total: Int { pieces.count + extras.count }
}

/// Choices that belong to the closet and go along with it. There is one.
public struct Setup: Item {
    public static let kind = ItemKind.setup
    public static let onlyID = UUID(uuidString: "00000000-0000-4000-8000-00000000C105")!
    public var id = Setup.onlyID, created = Date.now, updated = Date.now
    /// Wears before a wash by kind, where the person wants something else than usual. 0 is never.
    public var washAfter: [String: Int] = [:]
    public var currency: String?
    public init() {}
    public func wears(for k: Kind) -> Int? { if let n = washAfter[k.rawValue] { n == 0 ? nil : n } else { k.usualWears } }
}
