import CoreGraphics
import Foundation
import Model
import Testing
@testable import Drawings

/// The clothing editor: what can be made, what a touch finds, and that nothing old changes.
@Suite struct Editing {
    static func bytes(_ d: Design) -> Data? { let k = Form.named(d.form)!.kind.group; return Garments.image(Garments.sketch(d, hangs: k.hangs), group: k, scale: 3, hung: false)?.dataProvider?.data as Data? }
    static func fits(_ b: CGRect) -> Bool { b.width > 4 && b.height > 3 && b.width < 110 && b.height < 190 && b.minX.isFinite && b.minY.isFinite }
    /// The hundred real pieces: name, starting point, recipe.
    static let wishes: [(name: String, form: String, recipe: String)] = {
        let u = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../pieces.txt")
        return try! String(contentsOf: u, encoding: .utf8).split(separator: "\n").filter { !$0.hasPrefix("#") }.map { l in
            let p = l.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }, w = p[1].split(separator: " ", maxSplits: 1).map(String.init); return (p[0], w[0], w.count > 1 ? w[1] : "") }
    }()

    @Test func everyStartIsWhole() {
        #expect(Set(Form.all.map(\.id)).count == Form.all.count)
        for f in Form.all { let s = Garments.sketch(f.design, hangs: f.kind.group.hangs); #expect(s.layers.count > 1, "\(f.id)"); #expect(Self.fits(s.box), "\(f.id) \(s.box)"); #expect(Form.find(f.name).contains { $0.id == f.id }, "\(f.id)") }
        for k in Kind.allCases { #expect(Form.usual(for: k).kind == k, "\(k)") }
    }
    @Test func namesAreFoundHoweverTheyAreWritten() {
        for (t, id) in [("mock neck", "mocktee"), ("mockneck", "mocktee"), ("mock-neck", "mocktee"), ("v neck", "veetee"), ("vneck", "veejumper"), ("roll neck", "rollneck"), ("t shirt", "tshirt"), ("half zip", "halfzipjumper"), ("turtleneck", "rollneck")] {
            #expect(Form.find(t).contains { $0.id == id }, "\(t)")
        }
        #expect(Form.find("mock neck").first?.id == "mocktee"); #expect(Form.find("t shirt").first?.id == "tshirt")
        #expect(Model.Trait.neck.options(for: .upper).first { $0.id == "mock" }?.name == "mock neck")
    }
    @Test func aHundredRealPieces() {
        #expect(Self.wishes.count >= 100); var seen: [Data: String] = [:]
        for w in Self.wishes {
            guard let f = Form.named(w.form) else { Issue.record("\(w.name): no \(w.form)"); continue }
            var d = f.design; let wrong = d.read(w.recipe); #expect(wrong.isEmpty, "\(w.name): \(wrong)")
            // Only with what the editor offers for it.
            let traits = Set(d.family.areas.flatMap(\.traits).map(\.rawValue)), extras = Set(d.family.areas.flatMap(\.extras).map(\.rawValue))
            for c in d.choices.keys where f.design.choices[c] != d.choices[c] { #expect(traits.contains(c), "\(w.name): \(c) can't be chosen") }
            for e in d.extras where !f.design.extras.contains(e) { #expect(extras.contains(e), "\(w.name): \(e) can't be chosen") }
            #expect(Self.fits(Garments.sketch(d, hangs: f.kind.group.hangs).box), "\(w.name)")
            if let b = Self.bytes(d) { #expect(seen[b] == nil, "\(w.name) looks like \(seen[b] ?? "")"); seen[b] = w.name }
        }
    }
    /// The editor offers only what makes a difference, never an empty page, and between them all starts reach every choice there is.
    @Test(arguments: Family.allCases) func choicesShow(_ family: Family) async {
        var reached: Set<String> = []
        await withTaskGroup(of: (Set<String>, [String]).self) { g in
            for f in Form.all where f.family == family { g.addTask {
                var got: Set<String> = [], bad: [String] = []; let d = f.design, parts = Garments.sketch(d, hangs: f.kind.group.hangs).parts
                for a in family.areas {
                    let e = Garments.extras(d, a), p = Garments.parts(d, a); var some = !e.isEmpty || !p.isEmpty
                    for t in a.traits { let all = Garments.options(d, t); if !all.isEmpty { some = true; if !all.contains(where: { $0.id == d[t] }) { bad.append("\(f.id) \(t) hides \(d[t])") } }; got.formUnion(all.map { "\(t):\($0.id)" }) }
                    got.formUnion(e.map(\.rawValue)); got.formUnion(p.map { "part \($0.rawValue)" })
                    if !some, a.traits.contains(where: d.offers) || !a.extras.isEmpty || a.parts.contains(where: parts.contains) { bad.append("\(f.id) has nothing in \(a.id)") }
                }
                for p in parts where !family.areas.contains(where: { $0.parts.contains(p) }) { bad.append("\(f.id) \(p.rawValue) belongs to no area") }
                return (got, bad)
            } }
            for await (got, bad) in g { reached.formUnion(got); for b in bad { Issue.record("\(b)") } }
        }
        for a in family.areas { for t in a.traits { for o in t.options(for: family) where !reached.contains("\(t):\(o.id)") { Issue.record("no \(family) offers \(t):\(o.id)") } }
            for e in a.extras where !reached.contains(e.rawValue) { Issue.record("no \(family) offers \(e)") } }
    }
    /// Cuts have to be told apart at the size of a tile in the closet, in one color, or choosing them would be a word and nothing else.
    /// How much of the drawing changes at least, in hundredths: whole outlines a lot, a neck only around the neck.
    static let cuts = "tshirt fit 13.0 | tshirt length 7 | tshirt sleeve 5 | tshirt neck 0.9 | tshirt shoulders 2 | tshirt hem 2.5 | tshirt arm 1.5 | shirt fit 13 | shirt length 4 | shirt collar 0.5 | jumper fit 13 | jumper length 5 | bomber fit 13 | bomber length 5 | jeans leg 5 | jeans length 5 | skirt skirt 5 | skirt length 15 | dress fit 10 | dress skirt 3.5 | dress length 4 | dress waist 3.5".split(separator: "|").map { $0.split(separator: " ").map(String.init) }
    @Test(arguments: cuts) func cutsDifferWhenSmall(_ cut: [String]) {
        let id = cut[0], t = Model.Trait(rawValue: cut[1])!, least = Double(cut[2])!
        let d = Form.named(id)!.design, all = Garments.options(d, t); #expect(all.count > 3)
        for (n, a) in all.enumerated() { for b in all[(n + 1)...] { var x = d, y = d; x[t] = a.id; y[t] = b.id; let by = Garments.difference(x, y) * 100; #expect(by >= least, "\(id): \(a.name) and \(b.name) differ by \(by)") } }
    }
    /// Fit and length are chosen apart, so a t-shirt can be boxy and cropped.
    @Test func fitAndLengthAreTwoThings() {
        var looks: Set<Data> = [], n = 0; for f in Model.Trait.fit.options(for: .upper) { for l in Model.Trait.length.options(for: .upper) { var d = Form.named("tshirt")!.design; d[.fit] = f.id; d[.length] = l.id; looks.insert(Self.bytes(d)!); n += 1 } }
        #expect(looks.count == n)
    }
    @Test func fabricsAndPatternsShow() {
        for id in ["tshirt", "dress", "trousers", "sneakers", "tote"] {
            let d = Form.named(id)!.design
            func with(_ f: (inout Paint) -> Void) -> Data? { var n = d, k = Paint(.named("sage")); f(&k); n.paints["body"] = k; return Garments.image(Garments.sketch(n, hangs: true), group: .tops, scale: d.family == .upper ? 8 : 14, hung: false)?.dataProvider?.data as Data? }
            var seen: [Data: String] = [:]
            for x in Fabric.allCases { if let b = with({ $0.fabric = x }) { #expect(seen[b] == nil, "\(id) \(x) looks like \(seen[b]!)"); seen[b] = x.rawValue } }
            for x in Weave.allCases where x != .plain { if let b = with({ $0.weave = x }) { #expect(seen[b] == nil, "\(id) \(x) looks like \(seen[b]!)"); seen[b] = x.rawValue } }
            for w in Weave.allCases where w != .plain {
                #expect(with { $0.weave = w } != with { $0.weave = w; $0.size = 2 } || !w.scales, "\(id) \(w) size"); #expect(with { $0.weave = w } != with { $0.weave = w; $0.angle = 45 } || !w.turns, "\(id) \(w) direction")
                for n in 0..<w.colors { #expect(with { $0.weave = w; $0.more = [.named("navy"), .named("red")] } != with { $0.weave = w; $0.more = [.named("navy"), .named("red")]; $0.more[n] = .named("butter") }, "\(id) \(w) color \(n)") }
            }
        }
    }
    @Test func printsShow() {
        for f in Form.all where f.family.takesPrints {
            var d = f.design; d.prints = []; let was = Self.bytes(d), s = Garments.printSpot(d)
            d.prints = [Print(.shape(.star), color: d.paint.color.lightness > 50 ? .named("purple") : .named("mint"), x: s.x, y: s.y, size: s.size)]; #expect(Self.bytes(d) != was, "\(f.id)")
        }
        let t = Form.named("tshirt")!.design
        func with(_ w: Print.What) -> Data? { var d = t; d.prints = [Print(w, color: .named("red"))]; return Self.bytes(d) }
        #expect(Set(Motif.allCases.map { with(.shape($0)) }).count == Motif.allCases.count); #expect(Set(Print.Letters.allCases.map { with(.text("ab 7", $0)) }).count == Print.Letters.allCases.count)
        #expect(with(.lines([[-0.3, 0, 0.3, 0.2]])) != Self.bytes(t)); _ = with(.lines([])); _ = with(.lines([[]])); _ = with(.lines([[0, 0]])); _ = with(.text("", .plain)); _ = with(.text("🌷\nאב", .serif))
    }
    @Test func aTouchFindsTheParts() {
        func part(_ id: String, _ x: CGFloat, _ y: CGFloat, _ recipe: String = "") -> Part? { var d = Form.named(id)!.design; _ = d.read(recipe); return Garments.sketch(d, hangs: true).part(at: CGPoint(x: x, y: y)) }
        #expect(part("tshirt", 0, 35) == .body); #expect(part("tshirt", 24, 14) == .sleeves); #expect(part("tshirt", 60, 60) == nil); #expect(part("shirt", 0, 33) == .closing); #expect(part("shirt", 7, 6) == .collar); #expect(part("dress", 0, 80) == .below); #expect(part("trousers", 12, 60) == .body)
        // Every part that shows can be found somewhere, however small it is.
        for f in Form.all { let s = Garments.sketch(f.design, hangs: f.kind.group.hangs); var found: Set<Part> = []
            for x in stride(from: s.box.minX, through: s.box.maxX, by: 1.5) { for y in stride(from: s.box.minY, through: s.box.maxY, by: 1.5) { if let p = s.part(at: CGPoint(x: x, y: y)) { found.insert(p) } } }
            #expect(found.contains(.body) || f.family == .watch, "\(f.id) \(found)"); #expect(found.count >= min(s.parts.count, 2), "\(f.id) \(s.parts) but \(found)") }
    }
    @Test func pullingMovesThePoint() {
        for f in Form.all {
            let hangs = f.kind.group.hangs, plain = Garments.sketch(f.design, hangs: hangs), all = Garments.handles(f.design); #expect(Set(all.map(\.id)).count == all.count && all.count >= 4, "\(f.id)")
            for h in all {
                var d = f.design; d.pulls[h.id] = Pull(x: h.isCentered ? 0 : 4, y: 3); let s = Garments.sketch(d, hangs: hangs)
                #expect(s.layers.count == plain.layers.count && Self.fits(s.box), "\(f.id) \(h.id) \(s.box)"); #expect(abs(s.box.width - plain.box.width) < 16 && abs(s.box.height - plain.box.height) < 16, "\(f.id) \(h.id): \(plain.box) became \(s.box)")
                if h.isPaired { #expect(Garments.pull(d, h, left: true).width == -4); d.pulls[h.id + "<"] = Pull(x: 0, y: 0); #expect(Garments.pull(d, h, left: true) == .zero) }
            }
        }
        let b = Bend([CGPoint(x: 0, y: 0), CGPoint(x: 10, y: 0), CGPoint(x: 0, y: 30), CGPoint(x: 10, y: 30)], [.zero, .zero, .zero, CGSize(width: 5, height: 2)]), p = b.move(CGPoint(x: 10, y: 30)); #expect(abs(p.x - 15) < 0.2 && abs(p.y - 32) < 0.2)
    }
    /// However the upper of a shoe is pulled, the sole stays flat on the ground and the toes stay on it.
    @Test func aPulledShoeStaysAShoe() {
        func seen(_ d: Design) -> (sole: CGRect, upper: CGRect) {
            // The near one of the two is drawn last.
            let all = Garments.sketch(d, hangs: false).layers, one = all.suffix(all.count / 2); func space(_ p: Part) -> CGRect { one.first { $0.part == p && $0.line == nil && $0.alpha > 0.9 }?.path.boundingBoxOfPath ?? .null }
            return (space(.sole), space(.body))
        }
        // Every height of heel, sole and shaft, and every shape of upper.
        for f in ["sneakers", "runners", "hightops", "oxfords", "ballet", "clogs", "heels", "wedges", "laceboots", "tallboots", "cowboyboots", "slippers"].compactMap(Form.named) {
            let plain = seen(f.design), all = Garments.handles(f.design), upper = all.filter { !["sole", "heel"].contains($0.id) }; #expect(!plain.sole.isNull, "\(f.id)")
            func check(_ d: Design, _ what: String, flat: Bool) {
                let s = seen(d); if flat { #expect(abs(s.sole.minY - plain.sole.minY) < 0.05 && abs(s.sole.maxY - plain.sole.maxY) < 0.05, "\(f.id) \(what): \(s.sole) was \(plain.sole)") }
                #expect(s.upper.maxX - s.sole.maxX < max(plain.upper.maxX - plain.sole.maxX, 0) + 0.6, "\(f.id) \(what): the upper sticks out"); #expect(s.upper.maxY < s.sole.maxY + 0.05, "\(f.id) \(what): the upper is below the sole")
            }
            for x in [-30, 30] as [Double] { for y in [-40, 40] as [Double] {
                for h in all where x * y < 0 || h.id == "toe" { var d = f.design; d.pulls[h.id] = Pull(x: x, y: y); check(d, "\(h.id) \(x) \(y)", flat: upper.contains(h)); let r = Garments.reach(d, h), at = Garments.pull(d, h, left: false); #expect(r.x.contains(at.width) && r.y.contains(at.height)) }
                var d = f.design; for h in upper { d.pulls[h.id] = Pull(x: x, y: y) }; check(d, "all \(x) \(y)", flat: true)
            } }
            // As somebody pulled it on a real phone.
            var d = f.design; d.pulls = ["back": Pull(x: 0, y: -2), "vamp": Pull(x: -7, y: 4.7), "toe": Pull(x: 3.8, y: -1.3)]; check(d, "on the phone", flat: true)
        }
        // The dot stays under the finger, as far as it can go.
        for f in Form.all where f.family == .shoe {
            for h in Garments.handles(f.design) { for v in [CGSize(width: 2, height: -2), CGSize(width: -2, height: 1.5)] { var d = f.design; d.pulls[h.id] = Pull(x: v.width, y: v.height); let p = Garments.place(d, h, left: false), by = Garments.pull(d, h, left: false); #expect(hypot(p.x - h.at.x - by.width, p.y - h.at.y - by.height) < 1.2, "\(f.id) \(h.id) \(by): \(p) from \(h.at)") } }
        }
    }
    /// Pieces from version 1.0 (2) are drawn as they were there. The number was taken from its own code.
    @Test func oldPiecesLookTheSame() { #expect(Self.old() == 7412082694859964685) }
    static func old() -> UInt64 {
        var h: UInt64 = 0xcbf29ce484222325
        func add(_ v: Double) { var n = UInt64(bitPattern: Int64((v * 100).rounded())); for _ in 0..<8 { h = (h ^ (n & 255)) &* 0x100000001b3; n >>= 8 } }
        func add(_ p: CGPath) { p.applyWithBlock { e in let n = switch e.pointee.type { case .moveToPoint, .addLineToPoint: 1; case .addQuadCurveToPoint: 2; case .addCurveToPoint: 3; default: 0 }; add(Double(e.pointee.type.rawValue)); for i in 0..<n { add(e.pointee.points[i].x); add(e.pointee.points[i].y) } } }
        func add(_ p: Piece) { let s = Garments.sketch(p); for l in s.layers { add(l.path); add(Double(l.tint.hex)); add(l.alpha); add(l.line ?? -1); if let c = l.clip { add(c) } }; for v in [s.box.minX, s.box.minY, s.box.width, s.box.height] { add(v) } }
        for k in Kind.allCases {
            for w in k.patterns { add(Piece(k, colors: [.named("cream"), .named("rust")], pattern: w)) }
            func each(_ f: (inout Cut) -> Void) { var c = k.usualCut; f(&c); add(Piece(k, cut: c)) }
            for x in k.sleeves { each { $0.sleeve = x } }; for x in k.necks { each { $0.neck = x } }; for x in k.lengths { each { $0.length = x } }; for x in k.fits { each { $0.fit = x } }; for x in k.fronts { each { $0.front = x } }
        }
        return h
    }
    /// A closet as version 1.0 (2) wrote it, piece by piece: nothing is added, lost or drawn anew.
    @Test func oldClosetsStayAsTheyAre() throws {
        let u = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../closet-1.0.json"), d = try Data(contentsOf: u), all = try JSON.decoder().decode([Piece].self, from: d)
        #expect(all.count > 100 && all.allSatisfy { $0.design == nil })
        let a = try JSONSerialization.jsonObject(with: d) as! NSArray, b = try JSONSerialization.jsonObject(with: JSON.encoder().encode(all)) as! NSArray; #expect(a == b)
        for p in all { var q = p; q.become(p.type); #expect(q == p) }
    }
    /// What was made in the editor comes back whole, and an older version finds something near it in the same words.
    @Test func newPiecesComeBack() throws {
        var all = Form.all.map { Piece($0.design, created: Date(timeIntervalSince1970: 1_800_000_000)) } + Self.wishes.map { w in var d = Form.named(w.form)!.design; _ = d.read(w.recipe); return Piece(d, name: w.name, created: Date(timeIntervalSince1970: 1_800_000_000)) }
        all[0].draw({ var d = all[0].design!; d.pulls = ["hem": Pull(x: 3.2, y: -4), "hem<": Pull(x: 1, y: 0)]; d.prints = [Print(.lines([[0, 0.1, 0.2, 0.3]]), color: .named("red")), Print(.text("a\n1", .hand), color: .named("navy"), angle: 30)]; d.paints["body"] = Paint(Tint(hex: 0x123456), .knit, .tartan, more: [.named("red")], size: 1.7, angle: 35); return d }())
        let d = try JSON.encoder().encode(all); #expect(try JSON.decoder().decode([Piece].self, from: d) == all)
        for p in all { #expect(p.type == Form.named(p.design!.form)!.kind && p.cut == p.cut.fitted(to: p.type) && p.type.patterns.contains(p.pattern) && !p.colors.isEmpty, "\(p.title)"); #expect(!p.title.isEmpty) }
        if let out = ProcessInfo.processInfo.environment["PINZA_WRITE"] { try d.write(to: URL(filePath: out)) }
    }
    /// An old piece that somebody starts to change begins as what it was.
    @Test func oldPiecesCanBeChanged() {
        for k in Kind.allCases { for w in k.patterns { var p = Piece(k, colors: [.named("rust"), .named("cream")], pattern: w, name: "it"); let was = p, d = Design(from: p); p.draw(d); #expect(p.type == k && p.color == was.color && p.name == "it" && p.id == was.id, "\(k) \(w) became \(p.type) \(p.color.name)"); if w != .blocks { #expect(p.pattern == w || !k.patterns.contains(p.pattern), "\(k) \(w) became \(p.pattern)") } } }
        for k in Kind.allCases { for l in k.lengths { var c = k.usualCut; c.length = l; var p = Piece(k, cut: c); p.draw(Design(from: p)); #expect(p.cut.length == l, "\(k) \(l) became \(String(describing: p.cut.length))") }
            for l in k.sleeves { var c = k.usualCut; c.sleeve = l; var p = Piece(k, cut: c); p.draw(Design(from: p)); #expect(p.cut.sleeve == l, "\(k) \(l) became \(String(describing: p.cut.sleeve))") }
            for l in k.necks { var c = k.usualCut; c.neck = l; var p = Piece(k, cut: c); p.draw(Design(from: p)); #expect(p.cut.neck == l, "\(k) \(l) became \(String(describing: p.cut.neck))") } }
    }
    /// A whole page of drawn pieces has to be quick.
    @Test func drawingIsQuick() {
        let all = Self.wishes.map { w in var d = Form.named(w.form)!.design; _ = d.read(w.recipe); return d }
        // The work itself, not the waiting for other programs on a busy Mac.
        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        for d in all { let g = Form.named(d.form)!.kind.group; _ = Garments.image(Garments.sketch(d, hangs: g.hangs), group: g, scale: 4, hung: true) }
        let t = Duration.nanoseconds(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start)
        print("kinds: \(all.count) pieces drawn in \(t)"); #expect(t < .seconds(6))
    }
}
