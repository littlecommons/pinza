import Foundation
import Testing
@testable import Model

private let noon = Day("2026-12-20")!.date
private func day(_ n: Int) -> Day { Day(noon).adding(days: n) }
private func time(_ n: Int, _ hour: Double = 0) -> Date { day(n).date.addingTimeInterval(hour * 3600) }

/// Applies an edit the way the storage does.
extension Closet {
    mutating func apply(_ e: Edit) {
        func put<T: Item>(_ x: T, _ l: inout [T]) { if let i = l.firstIndex(where: { $0.id == x.id }) { l[i] = x } else { l.append(x) } }
        for x in e.changed { switch x { case let x as Piece: put(x, &pieces); case let x as DayLog: put(x, &days); case let x as Wash: put(x, &washes); case let x as Outfit: put(x, &outfits); case let x as Trip: put(x, &trips); default: break } }
        for x in e.removed { pieces.removeAll { $0.id == x.id }; days.removeAll { $0.id == x.id }; washes.removeAll { $0.id == x.id }; outfits.removeAll { $0.id == x.id } }
    }
}

@Suite struct Washing {
    @Test func countsWearsUntilDue() {
        let p = Piece(.shirt); var c = Closet(pieces: [p])
        #expect(c.state(p) == .ready(left: 2))
        c.apply(c.wear([p.id], on: day(0), at: time(0))); #expect(c.state(p) == .ready(left: 1))
        c.apply(c.wear([p.id], on: day(0), at: time(0, 1))); #expect(c.wearsSinceWash(p.id) == 1, "once a day counts once")
        c.apply(c.wear([p.id], on: day(1), at: time(1))); #expect(c.state(p) == .due)
        c.apply(c.wash([p.id], method: .machine, at: time(1, 5))); #expect(c.state(p) == .washing)
        c.apply(c.back([p.id], at: time(2))); #expect(c.state(p) == .ready(left: 2)); #expect(c.lastWashed(p.id) == day(1))
    }
    @Test func sameDayBeforeAndAfterAWash() {
        let p = Piece(.jeans); var c = Closet(pieces: [p])
        c.apply(c.wear([p.id], on: day(0), at: time(0, -3)))
        c.apply(c.wash([p.id], method: .machine, at: time(0), isDone: true)); #expect(c.wearsSinceWash(p.id) == 0)
        // An older day that is written down only now was before the wash.
        c.apply(c.wear([p.id], on: day(-2), at: time(0, 1))); #expect(c.wearsSinceWash(p.id) == 0); #expect(c.timesWorn(p) == 2)
        var d = c; d.apply(d.unwear([p.id], on: day(0))); d.apply(d.wear([p.id], on: day(0), at: time(0, 2))); #expect(d.wearsSinceWash(p.id) == 1)
    }
    @Test func wearingTakesItOffTheLineAndOutOfTheBasket() {
        let p = Piece(.tshirt), q = Piece(.jeans); var c = Closet(pieces: [p, q])
        c.apply(c.wash([p.id, q.id], method: .machine, at: time(0))); c.apply(c.wear([p.id], on: day(1), at: time(1)))
        #expect(c.state(c.piece(p.id)!) == .due); #expect(c.state(q) == .washing)
        c.apply(c.toBasket([q.id], at: time(1))); #expect(c.state(c.piece(q.id)!) == .basket)
        // A past day says nothing about where it is now.
        var past = c; past.apply(past.wear([q.id], on: day(-3), at: time(1))); #expect(past.state(past.piece(q.id)!) == .basket)
        c.apply(c.wear([q.id], on: day(1), at: time(1, 1))); #expect(c.state(c.piece(q.id)!).isReady)
    }
    @Test func copiesAndNever() {
        var socks = Piece(.socks); socks.count = 7
        var coat = Piece(.coat); var c = Closet(pieces: [socks, coat])
        #expect(c.state(socks) == .ready(left: 7)); #expect(c.state(coat) == .ready(left: nil))
        for n in 0..<7 { c.apply(c.wear([socks.id, coat.id], on: day(n), at: time(n))) }
        #expect(c.state(socks) == .due); #expect(c.state(coat) == .ready(left: nil))
        coat.washAfter = 3; c.apply(.init(changed: [coat])); #expect(c.state(coat) == .due)
        c.setup.washAfter["socks"] = 0; #expect(c.state(socks) == .ready(left: nil))
    }
    @Test func leavingKeepsHistoryDeletingDoesNot() {
        let p = Piece(.dress), q = Piece(.boots); var c = Closet(pieces: [p, q], outfits: [Outfit(pieces: [p.id, q.id])])
        c.apply(c.wear([p.id, q.id], on: day(0), at: time(0))); c.apply(c.wash([p.id], method: .hand, at: time(1)))
        var left = c; left.apply(left.leave([p.id], Leaving(how: .sold, day: day(2)), at: time(2)))
        #expect(left.present.count == 1); #expect(left.timesWorn(left.piece(p.id)!) == 1); #expect(left.state(left.piece(p.id)!) == .gone); #expect(left.washes[0].isOver)
        c.apply(c.delete([p.id])); #expect(c.days[0].pieces == [q.id]); #expect(c.washes.isEmpty); #expect(c.outfits[0].pieces == [q.id])
        c.apply(c.delete([q.id])); #expect(c.days.isEmpty && c.outfits.isEmpty)
    }
    @Test func loads() {
        func p(_ k: Kind, _ colors: String..., pattern: Pattern = .plain, wash: Care.Wash? = nil, material: String? = nil) -> Piece { var x = Piece(k, colors: colors.map(Tint.named), pattern: pattern); x.care.wash = wash; x.material = material; return x }
        let l = Load.suggest([p(.tshirt, "white", wash: .w60), p(.shirt, "cream", wash: .w40), p(.tshirt, "white", "navy", pattern: .stripes), p(.jeans, "navy"), p(.tshirt, "red"), p(.knitwear, "rust", material: "Merino wool"), p(.blazer, "navy", wash: .no), p(.boots, "black")])
        func n(_ x: Load.Lane) -> Int { l.first { $0.lane == x }?.pieces.count ?? 0 }
        #expect(n(.whites) == 2); #expect(l[0].degrees == 40); #expect(n(.colors) == 2); #expect(n(.darks) == 1); #expect(n(.hand) == 1); #expect(n(.dryClean) == 1); #expect(n(.wipe) == 1)
        #expect(l.reduce(0) { $0 + $1.pieces.count } == 8)
    }
    @Test func aired() {
        let p = Piece(.shirt); var c = Closet(pieces: [p])
        c.apply(c.wear([p.id], on: day(0), at: time(0))); c.apply(c.wash([p.id], method: .aired, at: time(0, 2), isDone: true))
        #expect(c.state(p) == .ready(left: 2)); #expect(c.lastWashed(p.id) == nil)
    }
}

@Suite struct Finding {
    @Test func words() {
        var a = Piece(.tshirt, colors: [.named("navy"), .named("white")], pattern: .stripes); a.brand = "Señor"; let b = Piece(.knitwear, colors: [.named("rust")])
        let c = Closet(pieces: [a, b]); var f = Finder()
        for (t, n) in [("", 2), ("tshirt", 1), ("t-shirt navy", 1), ("senor", 1), ("blue", 1), ("stripes rust", 0), ("jumper", 1)] { f.text = t; #expect(f.find(in: c).count == n, "\(t)") }
        f.text = ""; f.families = [.white]; #expect(f.find(in: c).map(\.id) == [a.id]); f.families = []; f.seasons = [.winter]; #expect(f.find(in: c).count == 2)
    }
    @Test func restingIsHonest() {
        let old = Piece(.coat, created: time(-200)), new = Piece(.coat, created: time(-5)); var c = Closet(pieces: [old, new])
        #expect(c.isResting(old, on: day(0))); #expect(!c.isResting(new, on: day(0)))
        c.apply(c.wear([old.id], on: day(-10), at: time(-10))); #expect(!c.isResting(old, on: day(0)))
    }
    @Test func costAndNumbers() {
        var p = Piece(.jeans); p.price = 80; var c = Closet(pieces: [p, Piece(.hat)]); #expect(c.costPerWear(p) == nil)
        for n in 0..<4 { c.apply(c.wear([p.id], on: day(-n), at: time(-n))) }
        #expect(c.costPerWear(p) == 20); p.wornBefore = 4; c.apply(.init(changed: [p])); #expect(c.costPerWear(p) == 10)
        let n = c.numbers(since: day(-1), on: day(0)); #expect(n.worn == 1 && n.days == 2 && n.most.first?.times == 2 && n.pieces == 2)
    }
    @Test func likeliestFirst() {
        let a = Piece(.tshirt, created: time(-90)), b = Piece(.jeans, created: time(-91)), d = Piece(.jeans, created: time(-92)); var c = Closet(pieces: [a, b, d])
        for n in 1..<4 { c.apply(c.wear([d.id], on: day(-n), at: time(-n))) }
        #expect(c.shelf(.bottoms, on: day(0)).map(\.id) == [d.id, b.id])
        c.apply(c.toBasket([d.id])); #expect(c.shelf(.bottoms, on: day(0)).map(\.id) == [b.id, d.id])
    }
    @Test func outfits() {
        let a = Piece(.tshirt), b = Piece(.jeans), o = Outfit(name: "sunday", pieces: [a.id, b.id]); var c = Closet(pieces: [a, b], outfits: [o])
        c.apply(c.wear([a.id, b.id], on: day(0), at: time(0))); #expect(c.lastWorn(o) == day(0)); #expect(c.outfit(of: [b.id, a.id])?.id == o.id); #expect(c.outfitsForToday[0].missing.map(\.id) == [a.id])
    }
}

@Suite struct Writing {
    @Test func everythingComesBack() throws {
        var p = Piece(.dress, colors: [.named("rust"), Tint(hex: 0x123456)], pattern: .flowers, name: "summer one"); p.care = Care(wash: .w30, iron: .no); p.lent = Loan(to: "ana", since: day(1)); p.gone = Leaving(how: .sold, day: day(2), price: 12); p.photo = Photo(original: UUID(), cutout: UUID()); p.seasons = [.summer]; p.basket = JSON.date(JSON.string(noon)); p.count = 2
        p.created = JSON.date(JSON.string(noon))!; p.updated = p.created
        #expect(try JSON.decoder().decode(Piece.self, from: JSON.encoder().encode(p)) == p)
        // The least that a file must say about a piece.
        let least = #"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","created":"2026-12-20T10:00:00.000Z","updated":"2026-12-20T10:00:00.000Z","type":"hat","cut":{},"pattern":"plain","care":{}}"#
        #expect(try JSON.decoder().decode(Piece.self, from: Data(least.utf8)).colors.isEmpty)
    }
    @Test func colorsHaveNames() {
        for s in Tint.palette { #expect(s.tint.name == s.name) }
        #expect(Tint(hex: 0xA01818).family == .red); #expect(Tint(hex: 0x101010).name == "black"); #expect(Tint(hex: 0x2B3A5C).name == "navy"); #expect(Tint(hex: 0xFFFFFF).name == "white")
    }
    @Test func everyKindIsWhole() {
        for k in Kind.allCases { #expect(!k.patterns.isEmpty && !k.name.isEmpty && k.name == k.name.lowercased()); var p = Piece(.dress, pattern: .flowers); p.become(k); #expect(k.patterns.contains(p.pattern)); #expect(p.cut == p.cut.fitted(to: k)) }
    }
}
