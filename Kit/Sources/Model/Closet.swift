import Foundation

/// Everything the person keeps, and what follows from it. Nothing that can be worked out is stored:
/// wears, washes and what is ready are always counted from the days and the washes themselves.
public struct Closet: Sendable {
    public var pieces: [Piece] = [] { didSet { index() } }
    public var outfits: [Outfit] = []
    public var days: [DayLog] = [] { didSet { index() } }
    public var washes: [Wash] = [] { didSet { index() } }
    public var trips: [Trip] = []
    public var setup = Setup()

    private var byID: [UUID: Int] = [:]
    private var wears: [UUID: [Wear]] = [:]
    private var cleaned: [UUID: [Cleaning]] = [:]
    private var byDay: [Day: Int] = [:]

    public struct Wear: Hashable, Sendable { public let day: Day, at: Date }
    public struct Cleaning: Hashable, Sendable { public let wash: UUID, started: Date, back: Date?, method: Wash.Method; public var day: Day { Day(started) } }

    public init() {}
    public init(pieces: [Piece] = [], outfits: [Outfit] = [], days: [DayLog] = [], washes: [Wash] = [], trips: [Trip] = [], setup: Setup = Setup()) {
        self.pieces = pieces; self.outfits = outfits; self.days = days; self.washes = washes; self.trips = trips; self.setup = setup
        index()
    }

    private mutating func index() {
        byID = Dictionary(pieces.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { a, _ in a })
        byDay = Dictionary(days.enumerated().map { ($1.day, $0) }, uniquingKeysWith: { a, _ in a })
        var w: [UUID: [Wear]] = [:], c: [UUID: [Cleaning]] = [:]
        for d in days { for x in d.worn { w[x.piece, default: []].append(Wear(day: d.day, at: x.at)) } }
        for x in washes { for e in x.entries { c[e.piece, default: []].append(Cleaning(wash: x.id, started: x.started, back: e.back, method: x.method)) } }
        wears = w.mapValues { $0.sorted { ($0.day, $0.at) < ($1.day, $1.at) } }
        cleaned = c.mapValues { $0.sorted { $0.started < $1.started } }
    }

    // MARK: Looking up

    public func piece(_ id: UUID?) -> Piece? { id.flatMap { byID[$0] }.map { pieces[$0] } }
    public func pieces(_ ids: [UUID]) -> [Piece] { ids.compactMap { piece($0) } }
    public func log(_ day: Day) -> DayLog? { byDay[day].map { days[$0] } }
    public func outfit(_ id: UUID?) -> Outfit? { outfits.first { $0.id == id } }
    /// What is in the closet now, also when it is in the wash or lent.
    public var present: [Piece] { pieces.filter { $0.gone == nil } }

    // MARK: Wearing

    public func wears(of id: UUID) -> [Wear] { wears[id] ?? [] }
    public func lastWorn(_ id: UUID) -> Day? { wears[id]?.last?.day }
    public func timesWorn(_ p: Piece) -> Int { wears(of: p.id).count + (p.wornBefore ?? 0) }
    /// Unknown without a price, and before the first wear.
    public func costPerWear(_ p: Piece) -> Double? { let n = timesWorn(p); return p.price.flatMap { n > 0 ? $0 / Double(n) : nil } }

    // MARK: Washing

    public enum State: Hashable, Sendable {
        /// Can be worn. `left` is how many more wears before a wash, nil when that isn't counted.
        case ready(left: Int?)
        /// Worn as often as it takes, and still in the closet.
        case due
        case basket, washing, lent, gone
        public var isReady: Bool { if case .ready = self { true } else { false } }
        /// Waits to be washed.
        public var isDirty: Bool { self == .due || self == .basket }
    }

    /// Every time it was washed or aired, oldest first.
    public func cleanings(of id: UUID) -> [Cleaning] { cleaned[id] ?? [] }
    public func lastWashed(_ id: UUID) -> Day? { cleaned[id]?.last { $0.method != .aired }?.day }

    /// Wears since it was last clean. On the day of a wash, what was written down before the wash went in with it.
    public func wearsSinceWash(_ id: UUID) -> Int {
        guard let all = wears[id] else { return 0 }
        guard let last = cleaned[id]?.last else { return all.count }
        let day = last.day
        return all.count { $0.day > day || ($0.day == day && $0.at > last.started) }
    }

    /// Wears before a wash for this piece, with all its copies. nil is never counted.
    public func limit(_ p: Piece) -> Int? {
        guard let n = p.washAfter.map({ $0 == 0 ? nil : $0 }) ?? setup.wears(for: p.type) else { return nil }
        return max(n, 1) * p.copies
    }

    public func state(_ p: Piece) -> State {
        if p.gone != nil { return .gone }
        if p.lent != nil { return .lent }
        if let last = cleaned[p.id]?.last, last.back == nil { return .washing }
        if p.basket != nil { return .basket }
        guard let limit = limit(p) else { return .ready(left: nil) }
        let left = limit - wearsSinceWash(p.id)
        return left > 0 ? .ready(left: left) : .due
    }

    public var dirty: [Piece] { present.filter { state($0).isDirty } }
    public var washing: [Piece] { present.filter { state($0) == .washing } }

    // MARK: For the shelves of today

    /// The pieces of a shelf with the likeliest first: what was worn often lately and can be worn. What can't be worn comes last.
    public func shelf(_ group: Group, on day: Day = .today) -> [Piece] {
        let here = present.filter { $0.type.group == group }
        let scored = here.map { p -> (Piece, Double) in
            var s = wears(of: p.id).reduce(0.0) { t, w in let ago = w.day.days(until: day); return ago < 0 ? t : t + exp(-Double(ago) / 30) }
            // Something new hasn't had its chance yet.
            if wears[p.id] == nil, Day(p.created).days(until: day) < 21 { s += 0.6 }
            if p.isFavorite { s += 0.3 }
            switch state(p) { case .ready: break; case .due: s -= 100; case .basket: s -= 200; case .washing: s -= 300; case .lent, .gone: s -= 400 }
            return (p, s)
        }
        return scored.sorted { ($0.1, $0.0.created) > ($1.1, $1.0.created) }.map(\.0)
    }

    /// Saved outfits, the ones that are ready and worn lately first.
    public var outfitsForToday: [(outfit: Outfit, missing: [Piece])] {
        outfits.compactMap { o -> (outfit: Outfit, missing: [Piece], last: Day?)? in
            let p = pieces(o.pieces).filter { $0.gone == nil }
            guard !p.isEmpty else { return nil }
            return (o, p.filter { !state($0).isReady }, lastWorn(o))
        }
        .sorted { a, b in a.missing.isEmpty != b.missing.isEmpty ? a.missing.isEmpty : (a.last?.description ?? "", a.outfit.created) > (b.last?.description ?? "", b.outfit.created) }
        .map { ($0.outfit, $0.missing) }
    }
    /// Days on which every piece of an outfit was worn.
    public func daysWorn(_ o: Outfit) -> [Day] { let all = Set(o.pieces); return all.isEmpty ? [] : days.filter { all.isSubset(of: $0.pieces) }.map(\.day).sorted() }
    public func lastWorn(_ o: Outfit) -> Day? { daysWorn(o).last }
    /// The saved outfit that is exactly these pieces.
    public func outfit(of ids: [UUID]) -> Outfit? { let s = Set(ids); return s.isEmpty ? nil : outfits.first { Set($0.pieces) == s } }
}

// MARK: - What the person does. Each gives back the items that changed; nothing else is touched.

public extension Closet {
    struct Edit: Sendable {
        public var changed: [any Item] = []
        public var removed: [any Item] = []
        public init(changed: [any Item] = [], removed: [any Item] = []) { self.changed = changed; self.removed = removed }
        public var isEmpty: Bool { changed.isEmpty && removed.isEmpty }
        public static func + (a: Edit, b: Edit) -> Edit { Edit(changed: a.changed + b.changed, removed: a.removed + b.removed) }
    }

    /// Writes down that these were worn. What was still in the wash or the basket was evidently back in the closet.
    func wear(_ ids: [UUID], on day: Day, at now: Date = .now) -> Edit {
        var log = log(day) ?? DayLog(day: day)
        let new = ids.filter { !log.pieces.contains($0) && piece($0) != nil }
        guard !new.isEmpty else { return Edit() }
        log.worn += new.map { .init(piece: $0, at: now) }
        var edit = Edit(changed: [log])
        guard day == Day(now) else { return edit }
        edit = edit + back(new, at: now)
        for id in new { if var p = piece(id), p.basket != nil { p.basket = nil; edit.changed.append(p) } }
        return edit
    }

    func unwear(_ ids: [UUID], on day: Day) -> Edit {
        guard var log = log(day) else { return Edit() }
        let before = log.worn.count
        log.worn.removeAll { ids.contains($0.piece) }
        guard log.worn.count != before else { return Edit() }
        return log.isEmpty ? Edit(removed: [log]) : Edit(changed: [log])
    }

    func note(_ text: String, on day: Day) -> Edit {
        var log = log(day) ?? DayLog(day: day)
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard t != log.note ?? "" else { return Edit() }
        log.note = t.isEmpty ? nil : t
        if log.isEmpty { return self.log(day) == nil ? Edit() : Edit(removed: [log]) }
        return Edit(changed: [log])
    }

    func toBasket(_ ids: [UUID], at now: Date = .now) -> Edit {
        // What goes into the basket isn't in the wash any more.
        var edit = back(ids, at: now)
        for var p in pieces(ids) where p.basket == nil { p.basket = now; edit.changed.append(p) }
        return edit
    }
    /// Out of the basket without a wash. It can still be due.
    func outOfBasket(_ ids: [UUID]) -> Edit { Edit(changed: pieces(ids).filter { $0.basket != nil }.map { var p = $0; p.basket = nil; return p }) }

    /// Puts pieces in the wash. With `isDone` they are back in the closet right away.
    func wash(_ ids: [UUID], method: Wash.Method, degrees: Int? = nil, name: String? = nil, at now: Date = .now, isDone: Bool = false) -> Edit {
        let list = pieces(ids).filter { state($0) != .washing }
        guard !list.isEmpty else { return Edit() }
        let w = Wash(started: now, method: method, degrees: method == .machine ? degrees : nil, name: name, entries: list.map { .init(piece: $0.id, back: isDone ? now : nil) })
        return Edit(changed: [w] + list.filter { $0.basket != nil }.map { var p = $0; p.basket = nil; return p })
    }

    /// Takes pieces off the line and into the closet.
    func back(_ ids: [UUID], at now: Date = .now) -> Edit {
        let wanted = Set(ids)
        return Edit(changed: washes.compactMap { w in
            guard w.entries.contains(where: { $0.back == nil && wanted.contains($0.piece) }) else { return nil }
            var w = w
            for i in w.entries.indices where w.entries[i].back == nil && wanted.contains(w.entries[i].piece) { w.entries[i].back = now }
            return w
        })
    }

    /// Something that never belonged in the closet goes, with every mention of it.
    func delete(_ ids: [UUID]) -> Edit {
        let s = Set(ids)
        var edit = Edit(removed: pieces(ids))
        for var d in days where d.worn.contains(where: { s.contains($0.piece) }) { d.worn.removeAll { s.contains($0.piece) }; if d.isEmpty { edit.removed.append(d) } else { edit.changed.append(d) } }
        for var o in outfits where o.pieces.contains(where: s.contains) { o.pieces.removeAll(where: s.contains); if o.pieces.isEmpty { edit.removed.append(o) } else { edit.changed.append(o) } }
        for var w in washes where w.entries.contains(where: { s.contains($0.piece) }) { w.entries.removeAll { s.contains($0.piece) }; if w.entries.isEmpty { edit.removed.append(w) } else { edit.changed.append(w) } }
        for var t in trips where t.pieces.contains(where: { s.contains($0.piece) }) { t.pieces.removeAll { s.contains($0.piece) }; edit.changed.append(t) }
        return edit
    }

    /// Given away, sold or worn out. It leaves the closet and the basket, and its history stays.
    func leave(_ ids: [UUID], _ how: Leaving, at now: Date = .now) -> Edit {
        var edit = back(ids, at: now)
        for var p in pieces(ids) { p.gone = how; p.basket = nil; p.lent = nil; edit.changed.append(p) }
        return edit
    }
}
