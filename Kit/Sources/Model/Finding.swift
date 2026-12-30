import Foundation

/// What the person is looking for in the closet.
public struct Finder: Hashable, Sendable {
    public enum Order: String, CaseIterable, Sendable { case kind, color, lately, rarely, new, often
        public var name: String { switch self { case .kind: "kind"; case .color: "color"; case .lately: "worn lately"; case .rarely: "not worn for long"; case .new: "newest"; case .often: "worn most" } } }
    public enum Status: String, CaseIterable, Sendable { case ready, dirty, washing, lent, favorite, resting
        public var name: String { switch self { case .ready: "ready to wear"; case .dirty: "needs a wash"; case .washing: "in the wash"; case .lent: "lent"; case .favorite: "favorites"; case .resting: "not worn for long" } } }
    public var text = ""
    public var groups: Set<Shelf> = []
    public var kinds: Set<Kind> = []
    public var families: Set<Tint.Family> = []
    public var seasons: Set<Season> = []
    public var status: Set<Status> = []
    public var order = Order.kind
    public init(groups: Set<Shelf> = [], kinds: Set<Kind> = []) { self.groups = groups; self.kinds = kinds }
    public var filters: Int { groups.count + kinds.count + families.count + seasons.count + status.count }
    public var isActive: Bool { filters > 0 || !words.isEmpty }
    var words: [String] { Self.plain(text).split(separator: " ").map(String.init) }
    static func plain(_ s: String) -> String { s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).replacingOccurrences(of: "-", with: "") }

    public func matches(_ p: Piece, in c: Closet, on day: Day = .today) -> Bool {
        if !groups.isEmpty, !groups.contains(p.type.group) { return false }
        if !kinds.isEmpty, !kinds.contains(p.type) { return false }
        if !families.isEmpty, !p.colors.prefix(p.pattern == .plain ? 1 : 2).contains(where: { families.contains($0.family) }) { return false }
        // A piece that says no season is for all of them.
        if !seasons.isEmpty, !p.seasons.isEmpty, seasons.isDisjoint(with: p.seasons) { return false }
        if !status.isEmpty {
            let s = c.state(p)
            let ok = status.contains { x in switch x { case .ready: s.isReady; case .dirty: s.isDirty; case .washing: s == .washing; case .lent: s == .lent; case .favorite: p.isFavorite; case .resting: c.isResting(p, on: day) } }
            if !ok { return false }
        }
        let words = words
        guard !words.isEmpty else { return true }
        let hay = Self.plain(([p.title, p.type.name, p.type.plural, p.type.group.name, p.name, p.brand, p.size, p.material, p.place, p.notes, p.pattern == .plain ? nil : p.pattern.name, p.lent?.to] + p.colors.map(\.name) + p.colors.map(\.family.name) + p.seasons.map(\.rawValue)).compactMap { $0 }.joined(separator: " "))
        return words.allSatisfy(hay.contains)
    }

    public func find(in c: Closet, on day: Day = .today) -> [Piece] {
        let found = c.present.filter { matches($0, in: c, on: day) }
        func far(_ p: Piece) -> Day { c.lastWorn(p.id) ?? p.bought.map { min($0, Day(p.created)) } ?? Day(p.created) }
        let places = Dictionary(uniqueKeysWithValues: Kind.allCases.enumerated().map { ($1, $0) }), shades = Dictionary(uniqueKeysWithValues: Tint.Family.allCases.enumerated().map { ($1, $0) })
        switch order {
        case .kind: return found.sorted { (places[$0.type]!, shades[$0.color.family]!, -$0.color.lightness, $0.created) < (places[$1.type]!, shades[$1.color.family]!, -$1.color.lightness, $1.created) }
        case .color: return found.sorted { (shades[$0.color.family]!, -$0.color.lightness, $0.created) < (shades[$1.color.family]!, -$1.color.lightness, $1.created) }
        case .lately: return found.sorted { (c.lastWorn($0.id)?.description ?? "", $0.created) > (c.lastWorn($1.id)?.description ?? "", $1.created) }
        case .rarely: return found.sorted { (far($0), $0.created) < (far($1), $1.created) }
        case .new: return found.sorted { $0.created > $1.created }
        case .often: return found.sorted { (c.timesWorn($0), $0.created) > (c.timesWorn($1), $1.created) }
        }
    }
}

public extension Closet {
    /// How long is long: three months, counted from when the app first knew it.
    static let restingAfter = 90
    func daysResting(_ p: Piece, on day: Day = .today) -> Int { (lastWorn(p.id) ?? Day(p.created)).days(until: day) }
    func isResting(_ p: Piece, on day: Day = .today) -> Bool {
        guard p.gone == nil, p.lent == nil else { return false }
        return daysResting(p, on: day) >= Self.restingAfter
    }

    struct Numbers: Sendable, Equatable {
        public var pieces = 0, copies = 0
        /// Different pieces worn in the time looked at, and days written down in it.
        public var worn = 0, days = 0
        public var most: [Counted] = []
        /// The lowest cost for each wear, of what has a price and was worn.
        public var cheapest: [Priced] = []
        public var resting: [UUID] = []
        public var families: [(Tint.Family, Int)] = []
        public var spent: Double?
        public var priced = 0
        public var washes = 0
        public struct Counted: Sendable, Equatable { public let piece: UUID, times: Int }
        public struct Priced: Sendable, Equatable { public let piece: UUID, cost: Double }
        public static func == (a: Numbers, b: Numbers) -> Bool { a.pieces == b.pieces && a.worn == b.worn && a.days == b.days && a.most == b.most && a.cheapest == b.cheapest && a.resting == b.resting && a.washes == b.washes }
    }

    /// Plain counts. `since` nil looks at everything that was written down.
    func numbers(since: Day? = nil, on day: Day = .today) -> Numbers {
        var n = Numbers()
        let here = present
        n.pieces = here.count; n.copies = here.reduce(0) { $0 + $1.copies }
        let logs = days.filter { l in !l.worn.isEmpty && l.day <= day && l.day >= (since ?? l.day) }
        n.days = logs.count
        var times: [UUID: Int] = [:]
        for l in logs { for id in Set(l.pieces) { times[id, default: 0] += 1 } }
        n.worn = here.count { times[$0.id] != nil }
        n.most = times.filter { piece($0.key) != nil }.map { .init(piece: $0.key, times: $0.value) }.sorted { ($0.times, $0.piece.uuidString) > ($1.times, $1.piece.uuidString) }
        n.cheapest = here.compactMap { p in costPerWear(p).map { .init(piece: p.id, cost: $0) } }.sorted { ($0.cost, $0.piece.uuidString) < ($1.cost, $1.piece.uuidString) }
        n.resting = here.filter { isResting($0, on: day) }.sorted { daysResting($0, on: day) > daysResting($1, on: day) }.map(\.id)
        n.families = Dictionary(grouping: here, by: \.color.family).map { ($0.key, $0.value.count) }.sorted { ($0.1, $0.0.rawValue) > ($1.1, $1.0.rawValue) }
        let prices = here.compactMap(\.price); n.priced = prices.count; n.spent = prices.isEmpty ? nil : prices.reduce(0, +)
        n.washes = washes.count { w in w.method != .aired && Day(w.started) >= (since ?? Day(w.started)) }
        return n
    }
}
