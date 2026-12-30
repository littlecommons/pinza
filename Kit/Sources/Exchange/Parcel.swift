import Foundation
import Model
import Storage

/// A closet in a file: a zip with everything as JSON, a list of the clothes to open in any spreadsheet, and the pictures.
public struct Parcel: Sendable {
    public static let format = "little commons closet", version = 1
    public static let sizeLimit = 1024 * 1024 * 1024
    public var closet: Closet
    public var pictures: [UUID: Data]
    /// Items in a file that couldn't be understood. The person is told before anything is saved.
    public var unreadable = 0
    public init(closet: Closet, pictures: [UUID: Data] = [:]) { self.closet = closet; self.pictures = pictures }

    public enum Trouble: Error, Equatable, Sendable { case notACloset, newerVersion, damaged, tooBig }

    private struct Head: Codable { var format: String, version: Int, made: Date }
    private struct Body: Encodable { var format = Parcel.format, version = Parcel.version, made: Date; var pieces: [Piece], outfits: [Outfit], days: [DayLog], washes: [Wash], trips: [Trip], setup: Setup }
    /// One broken item must not take the others with it.
    private struct Loose<T: Decodable>: Decodable { let value: T?; init(from d: any Decoder) throws { value = try? T(from: d) } }
    private struct Lists: Decodable { var pieces: [Loose<Piece>]?, outfits: [Loose<Outfit>]?, days: [Loose<DayLog>]?, washes: [Loose<Wash>]?, trips: [Loose<Trip>]?, setup: Loose<Setup>? }

    // MARK: Out

    public func file(made: Date = .now) throws -> Data {
        let c = closet
        let json = try JSON.encoder(pretty: true).encode(Body(made: made, pieces: c.pieces, outfits: c.outfits, days: c.days, washes: c.washes, trips: c.trips, setup: c.setup))
        let used = Set(c.pieces.flatMap(\.pictures))
        do {
            return try Zip.make([("closet.json", json), ("clothes.csv", Data(csv.utf8))] + pictures.filter { used.contains($0.key) }.sorted { $0.key.uuidString < $1.key.uuidString }.map { ("pictures/\($0.key.uuidString).\(Pictures.ending($0.value))", $0.value) })
        } catch ZipError.tooBig { throw Trouble.tooBig }
    }

    /// One line for each piece, for people who like a table.
    public var csv: String {
        func q(_ s: String?) -> String {
            var s = s ?? ""
            // A spreadsheet must not take a name for a formula.
            if let f = s.first, "=+-@\t\r".contains(f), Double(s) == nil { s = "'" + s }
            return s.contains { ",\"\n\r".contains($0) } ? "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" : s
        }
        var out = "name,kind,colors,pattern,brand,size,material,seasons,where,price,bought,how many,times worn,last worn,wears since wash,last washed,cost per wear,lent to,left,notes\r\n"
        for p in closet.pieces {
            let cost = closet.costPerWear(p).map { String(format: "%.2f", $0) }
            out += [p.title, p.type.name, p.colors.map(\.name).joined(separator: " "), p.pattern.name, p.brand, p.size, p.material, p.seasons.map(\.rawValue).joined(separator: " "), p.place, p.price.map { "\($0)" }, p.bought?.description, "\(p.copies)",
                    "\(closet.timesWorn(p))", closet.lastWorn(p.id)?.description, "\(closet.wearsSinceWash(p.id))", closet.lastWashed(p.id)?.description, cost, p.lent?.to, p.gone.map { "\($0.how.name) \($0.day)" }, p.notes].map(q).joined(separator: ",") + "\r\n"
        }
        return out
    }

    // MARK: In

    public init(file data: Data) throws {
        var json = data, pictures: [UUID: Data] = [:]
        if Zip.isZip(data) {
            let files: [String: Data]
            do { files = try Zip.read(data) } catch ZipError.tooBig { throw Trouble.tooBig } catch { throw Trouble.damaged }
            guard let main = files["closet.json"] ?? files.first(where: { $0.key.hasSuffix("/closet.json") })?.value else { throw Trouble.notACloset }
            json = main
            for (name, body) in files {
                let parts = name.split(separator: "/")
                guard parts.dropLast().last == "pictures", let id = parts.last.flatMap({ UUID(uuidString: String($0.prefix(36))) }), let safe = Pictures.checked(body) else { continue }
                pictures[id] = safe
            }
        }
        guard let head = try? JSON.decoder().decode(Head.self, from: json), head.format == Self.format else { throw Trouble.notACloset }
        guard head.version <= Self.version else { throw Trouble.newerVersion }
        guard let l = try? JSON.decoder().decode(Lists.self, from: json) else { throw Trouble.damaged }
        var bad = 0
        func good<T>(_ x: [Loose<T>]?) -> [T] { let r = (x ?? []).compactMap(\.value); bad += (x?.count ?? 0) - r.count; return r }
        closet = Closet(pieces: good(l.pieces), outfits: good(l.outfits), days: good(l.days), washes: good(l.washes), trips: good(l.trips), setup: l.setup?.value ?? Setup())
        self.pictures = pictures; unreadable = bad
    }

    // MARK: Bringing it into a closet that is already there

    /// What a file would change. Nothing here is saved yet.
    public struct Plan: Sendable {
        public var new: [any Item] = []
        /// Already here, but different in the file: what is here, and what the file has.
        public var different: [(mine: any Item, theirs: any Item)] = []
        public var same = 0
        /// Days on which both sides wrote something. They are put together, and nothing is lost.
        public var joined: [DayLog] = []
        public func count(_ k: ItemKind) -> Int { new.count { type(of: $0).kind == k } }
        public var isEmpty: Bool { new.isEmpty && different.isEmpty && joined.isEmpty }
    }

    public func plan(into mine: Closet) -> Plan {
        var plan = Plan()
        func plain<T: Item>(_ x: T) -> T { var x = x; x.updated = .distantPast; return x }
        func compare<T: Item>(_ theirs: [T], _ here: [T]) {
            let known = Dictionary(here.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            var seen = Set<UUID>()
            for x in theirs where seen.insert(x.id).inserted {
                if let old = known[x.id] { if plain(old) == plain(x) { plan.same += 1 } else { plan.different.append((old, x)) } } else { plan.new.append(x) }
            }
        }
        compare(closet.pieces, mine.pieces); compare(closet.outfits, mine.outfits); compare(closet.washes, mine.washes); compare(closet.trips, mine.trips)
        var days: [Day: DayLog] = [:]
        for x in closet.days { if var d = days[x.day] { d.worn += x.worn.filter { !d.pieces.contains($0.piece) }; days[x.day] = d } else { days[x.day] = x } }
        for x in days.values.sorted(by: { $0.day < $1.day }) {
            guard var old = mine.log(x.day) else { plan.new.append(x); continue }
            let more = x.worn.filter { !old.pieces.contains($0.piece) }, notes = [old.note, x.note].compactMap { $0 }
            let note = notes.count == 2 && notes[0] != notes[1] ? notes.joined(separator: "\n") : notes.first
            if more.isEmpty && note == old.note { plan.same += 1 } else { old.worn += more; old.note = note; plan.joined.append(old) }
        }
        if !closet.setup.washAfter.isEmpty || closet.setup.currency != nil {
            if mine.setup.washAfter.isEmpty && mine.setup.currency == nil { plan.new.append(closet.setup) } else if plain(mine.setup) == plain(closet.setup) { plan.same += 1 } else { plan.different.append((mine.setup, closet.setup)) }
        }
        return plan
    }

    /// The changes for a plan. Where both sides differ, the person says whose stays.
    public func changes(_ plan: Plan, takingTheirs: Bool) throws -> [Change] {
        let items = plan.new + plan.joined as [any Item] + (takingTheirs ? plan.different.map(\.theirs) : [])
        let wanted = Set(items.compactMap { $0 as? Piece }.flatMap(\.pictures))
        return try items.map(Change.save) + pictures.filter { wanted.contains($0.key) }.map { .putPicture($0.key, $0.value) }
    }
    /// Pictures that pieces in the file mention and the file doesn't hold.
    public var missingPictures: Int { closet.pieces.flatMap(\.pictures).count { pictures[$0] == nil } }
}
