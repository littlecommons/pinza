import CoreGraphics
import Foundation
import Model

// What fingers do with a drawing: touch a part, pull a point.

extension Sketch {
    public var parts: Set<Part> { Set(layers.compactMap(\.part)) }
    /// The part on top at a point, in centimeters. Buttons and stones may be missed by `slop`, or nobody could touch them.
    public func part(at p: CGPoint, slop: CGFloat = 2) -> Part? {
        // What is thin or small, or drawn with lines alone.
        let small = Set<Part>([.closing, .metal, .gem, .laces, .pompom, .cuffs, .straps]).union(parts.subtracting(layers.filter { $0.line == nil && $0.alpha > 0.35 }.compactMap(\.part)))
        for l in layers.reversed() {
            guard let part = l.part, l.alpha > 0.3 || l.line == nil && l.alpha > 0.15 else { continue }
            if let c = l.clip, !c.contains(p) { continue }
            let b = l.path.boundingBox
            if small.contains(part), b.width < 7 || b.height < 7 || l.line != nil { if (l.line == nil ? l.path : l.path.copy(strokingWithWidth: slop * 2, lineCap: .round, lineJoin: .round, miterLimit: 2)).contains(p) || max(b.width, b.height) < 7 && b.insetBy(dx: -slop, dy: -slop).contains(p) { return part }; continue }
            if l.line == nil ? l.path.contains(p) : (l.line! > 1.2 && l.path.copy(strokingWithWidth: l.line!, lineCap: .round, lineJoin: .round, miterLimit: 2).contains(p)) { return part }
        }
        return nil
    }
    /// The shape of a part, to show which one was touched.
    public func outline(of part: Part) -> CGPath {
        let m = CGMutablePath(); for l in layers where l.part == part && l.line == nil && l.alpha > 0.35 && l.coarse == 0 && l.clip == nil { m.addPath(l.path) }
        if m.isEmpty { for l in layers where l.part == part { if l.line == nil { m.addPath(l.clip.map { l.path.intersection($0) } ?? l.path) } else if l.line! > 1.2 { m.addPath(l.path.copy(strokingWithWidth: l.line!, lineCap: .round, lineJoin: .round, miterLimit: 2)) } } }
        return m
    }
}

/// A point of a drawing that can be pulled. Its name stays the same, wherever the drawing puts it.
public struct Handle: Identifiable, Sendable, Hashable {
    public let id: String, name: String, at: CGPoint
    /// Has a twin on the other side, called the same with "<" behind it.
    public let isPaired: Bool
    /// In the middle of something with two equal sides, so it only goes up and down.
    public let isCentered: Bool
    init(_ id: String, _ name: String, _ x: CGFloat, _ y: CGFloat, one: Bool = false) { self.id = id; self.name = name; at = CGPoint(x: x, y: y); isPaired = !one && x != 0; isCentered = !one && x == 0 }
}

extension Garments {
    /// Where the drawing can be pulled, before anybody pulled.
    public static func handles(_ d: Design) -> [Handle] {
        switch d.family {
        case .upper, .dress, .overall:
            let f = Frame(d); var a = [Handle("neck", "neck", 0, max(d.neckDepth, 2)), Handle("shoulder", "shoulder", f.s, f.sy), Handle("side", "under the arm", f.c, f.ay), Handle("waist", "waist", f.w, f.wy)]
            if let s = Tailor(d).sleeveEnd(f) { a.append(Handle("sleeve", "end of the sleeve", s.x, s.y)) }
            if d.family == .upper { a += [Handle("hem", "hem", f.h, f.l), Handle("middle", "middle of the hem", 0, f.l)] }
            else if d.family == .dress { let k = Skirt(d, waist: f.w, at: f.wy); a += [Handle("hip", "hip", f.w + (k.h - f.w) * 0.45, f.wy + (k.end - f.wy) * 0.42), Handle("hem", "hem", k.h, k.end), Handle("middle", "middle of the hem", 0, k.end)] }
            else { let g = Legs(d, waist: f.w, at: f.wy, onto: true); a += [Handle("knee", "knee", (g.outer + f.w) / 2 + 1, (g.end + g.crotch) / 2), Handle("hem", "end of the leg", g.outer, g.end), Handle("inner", "inside of the leg", g.inner, g.end), Handle("middle", "between the legs", 0, g.crotch)] }
            return a
        case .trousers: let y: CGFloat = d[.top] == "bib" ? 33 : d[.top] == "paperbag" ? 5 : 0, g = Legs(d, waist: 18.4, at: y, onto: false); return [Handle("waist", "waist", 18.4, y), Handle("hip", "hip", 23, y + 18), Handle("knee", "knee", (g.outer + 23) / 2, (g.end + g.crotch) / 2), Handle("hem", "end of the leg", g.outer, g.end), Handle("inner", "inside of the leg", g.inner, g.end), Handle("middle", "between the legs", 0, g.crotch)]
        case .skirt: let k = Skirt(d, waist: 16.6, at: 0); return [Handle("waist", "waist", 16.6, 0), Handle("hip", "hip", 16.6 + (k.h - 16.6) * 0.45, k.end * 0.42), Handle("hem", "hem", k.h, k.end), Handle("middle", "middle of the hem", 0, k.end)]
        case .shoe:
            let l = Tailor.Last(d); func on(_ id: String, _ name: String, _ x: CGFloat, _ y: CGFloat) -> Handle { let p = l.on(CGPoint(x: x, y: y)); return Handle(id, name, p.x, p.y, one: true) }
            return [on("toe", "toes", 15, -1.6), on("vamp", "instep", 6, -6.6), on("top", "front of the opening", l.tall > 0 ? 0.8 : 0, l.tall > 0 ? 0.5 - l.tall : -11.6), on("back", "back of the opening", -14, l.tall > 0 ? 1 - l.tall : -10.6),
                    Handle("sole", "sole in front", l.on(CGPoint(x: 14, y: 0)).x, 10, one: true), Handle("heel", "heel", -14, 10, one: true)]
        default:
            // The corners and the middles of its sides.
            var plain = d; plain.pulls = [:]; let paired = [.glove, .sock].contains(d.family), b = paired ? Tailor.single(plain) : sketch(plain, hangs: false).box, one = abs(b.midX) > 1.4
            if one { return [Handle("nw", "top left", b.minX, b.minY, one: true), Handle("n", "top", b.midX, b.minY, one: true), Handle("ne", "top right", b.maxX, b.minY, one: true), Handle("w", "left", b.minX, b.midY, one: true), Handle("e", "right", b.maxX, b.midY, one: true), Handle("sw", "bottom left", b.minX, b.maxY, one: true), Handle("s", "bottom", b.midX, b.maxY, one: true), Handle("se", "bottom right", b.maxX, b.maxY, one: true)] }
            return [Handle("n", "top", 0, b.minY), Handle("ne", "top corner", b.maxX, b.minY), Handle("e", "side", b.maxX, b.midY), Handle("se", "bottom corner", b.maxX, b.maxY), Handle("s", "bottom", 0, b.maxY)]
        }
    }
    /// The space a print takes, in centimeters.
    public static func space(of p: Print) -> CGRect { let b = Tailor.path(p).boundingBox; return b.isNull || b.isEmpty ? CGRect(x: p.x - 2, y: p.y - 2, width: 4, height: 4) : b }
    /// How far a handle can go. A shoe stays one that a foot fits in.
    public static func reach(_ d: Design, _ h: Handle) -> (x: ClosedRange<Double>, y: ClosedRange<Double>) {
        guard d.family == .shoe else { return (-30...30, -40...40) }
        let l = Tailor.Last(d)
        return switch h.id {
        case "toe": (-4...7, -4...2)
        case "vamp": (-5...6, -8...3.5)
        case "top", "back": (-5...5, -14...max(3, l.tall * 0.4))
        case "sole": (-4...7, -5...2)
        default: (-4...4, l.rise > 2 ? -l.rise * 0.35...5 : -4...3)
        }
    }
    /// Where a handle is now, on the drawing as it was pulled.
    public static func place(_ d: Design, _ h: Handle, left: Bool) -> CGPoint {
        if d.family == .shoe { return ShoeBend(d).move(h.at, isSole: ["sole", "heel"].contains(h.id)) }
        let by = pull(d, h, left: left); return CGPoint(x: (left ? -h.at.x : h.at.x) + by.width, y: h.at.y + by.height)
    }
    /// How far a handle was pulled. The left one follows the right one until it is pulled by itself.
    public static func pull(_ d: Design, _ h: Handle, left: Bool) -> CGSize {
        if d.family == .shoe { guard let p = d.pulls[h.id] else { return .zero }; let r = reach(d, h); return CGSize(width: min(max(p.x, r.x.lowerBound), r.x.upperBound), height: min(max(p.y, r.y.lowerBound), r.y.upperBound)) }
        if left, let p = d.pulls[h.id + "<"] { return CGSize(width: p.x, height: p.y) }
        guard let p = d.pulls[h.id] else { return .zero }; return CGSize(width: left ? -p.x : p.x, height: p.y)
    }
}

extension Tailor {
    /// Moves everything along with the points that were pulled, the way a thin sheet would bend. Points that weren't pulled hold still.
    func warped(_ layers: [Layer]) -> [Layer] {
        guard !d.pulls.isEmpty else { return layers }
        if d.family == .shoe {
            let b = ShoeBend(d); var known: [Int: [ObjectIdentifier: (CGPath, CGPath)]] = [:]
            func path(_ p: CGPath, _ isSole: Bool) -> CGPath { let k = ObjectIdentifier(p), n = isSole ? 1 : 0; if let (_, m) = known[n]?[k] { return m }; let m = p.mapped { b.move($0, isSole: isSole) }; known[n, default: [:]][k] = (p, m); return m }
            return layers.map { l in let isSole = l.part == .sole || l.part == .heel; var n = l; n.path = path(l.path, isSole); n.clip = l.clip.map { path($0, isSole) }; return n }
        }
        let all = Garments.handles(d), hasArms = layers.contains(where: \.isArm)
        func bend(_ hs: [Handle]) -> Bend {
            var from: [CGPoint] = [], by: [CGSize] = []
            for h in hs { from.append(h.at); by.append(Garments.pull(d, h, left: false)); if h.isPaired { from.append(CGPoint(x: -h.at.x, y: h.at.y)); by.append(Garments.pull(d, h, left: true)) } }
            return Bend(from, by, reach: 2)
        }
        let body = bend(hasArms ? all.filter { $0.id != "sleeve" } : all), arms = hasArms ? bend(all.filter { ["sleeve", "shoulder", "side"].contains($0.id) }) : body
        // The same outline is a clip many times over.
        var known: [Int: [ObjectIdentifier: (CGPath, CGPath)]] = [:]
        func path(_ p: CGPath, _ isArm: Bool) -> CGPath { let k = ObjectIdentifier(p), n = isArm ? 1 : 0; if let (_, m) = known[n]?[k] { return m }; let m = p.mapped((isArm ? arms : body).move); known[n, default: [:]][k] = (p, m); return m }
        return layers.map { l in var n = l; n.path = path(l.path, l.isArm); n.clip = l.clip.map { path($0, l.isArm) }; return n }
    }
    /// The space of one of a pair.
    static func single(_ d: Design) -> CGRect {
        if d.family == .sock { let h: CGFloat = switch d[.length] { case "low": 5; case "ankle": 9; case "knee": 30; default: 17 }; return CGRect(x: -6, y: -h, width: 21, height: h + 11.6) }
        let l: CGFloat = switch d[.length] { case "short": 8; case "long": 30; default: 12 }; return CGRect(x: -10, y: -14, width: 17, height: 14 + l)
    }
    /// Prints lie on the first piece of fabric, whatever came on top of it.
    mutating func printOnTop() { if !d.prints.isEmpty, let p = layers.first(where: { $0.part == .body && $0.line == nil })?.path { print(on: p) } }
}
extension Family {
    public var takesPrints: Bool { ![.shoe, .glasses, .jewelry, .watch, .belt, .glove, .sock, .bra].contains(self) }
}
/// How a shoe gives way. The sole is stiff: only its own two points and the length of the toes move it. The upper is sewn to it,
/// so it follows the sole all along the seam and bends freely above.
struct ShoeBend {
    private let last: Tailor.Last, heel: CGSize, sole: CGSize
    private var front: CGFloat, upper = Bend([], [])
    init(_ d: Design) {
        let all = Garments.handles(d); func by(_ id: String) -> CGSize { all.first { $0.id == id }.map { Garments.pull(d, $0, left: false) } ?? .zero }
        last = Tailor.Last(d); heel = by("heel"); sole = by("sole"); front = min(max(sole.width + by("toe").width, -5), 8)
        var from: [CGPoint] = [], to: [CGSize] = []
        for h in all where !["sole", "heel"].contains(h.id) { let g = ground(h.at), p = by(h.id); from.append(h.at); to.append(CGSize(width: g.width + (h.id == "toe" ? 0 : p.width), height: g.height + p.height)) }
        for x in stride(from: -14, through: 14, by: 7) as StrideThrough<CGFloat> { let p = CGPoint(x: x, y: last.seam(x)); from.append(p); to.append(ground(p)) }
        upper = Bend(from, to, reach: 9)
    }
    /// What the sole does at a point, and with it all that stands on it.
    private func ground(_ p: CGPoint) -> CGSize {
        let e = Tailor.Last.soft((p.x + 14) / 28), seam = last.seam(p.x)
        // A real heel gets longer or shorter; without one the shoe tilts.
        let deep = last.rise > 2 ? min(max((p.y - last.seam(-14)) / (10 - last.seam(-14)), 0), 1) : 1
        // Going forward or back matters less the higher it is.
        let near = Tailor.Last.soft(1 - (seam - 2 - p.y) / 12)
        return CGSize(width: (heel.width * (1 - e) * (last.rise > 2 ? deep : 1) + front * e) * near, height: heel.height * (1 - e) * deep + sole.height * e)
    }
    func move(_ p: CGPoint, isSole: Bool) -> CGPoint {
        let g = ground(p); if isSole { return CGPoint(x: p.x + g.width, y: p.y + g.height) }
        let above = last.seam(p.x) - p.y, s = Tailor.Last.soft(above / 1.5), u = upper.move(p)
        // Never through the sole, nor further forward than it reaches.
        return CGPoint(x: min(p.x + g.width * (1 - s) + (u.x - p.x) * s, max(p.x, 15.4) + front), y: min(p.y + g.height * (1 - s) + (u.y - p.y) * s, last.seam(p.x) + g.height - above * 0.25))
    }
}
/// A smooth way through given points: the thin plate spline.
struct Bend {
    private let from: [CGPoint]
    private var x: [Double] = [], y: [Double] = []
    /// Further out than this from the points, things go along with what is nearest, or they'd fly away.
    private var room = CGRect.null
    private static func u(_ dx: Double, _ dy: Double) -> Double { let q = dx * dx + dy * dy; return q < 1e-9 ? 0 : q * log(q) }
    init(_ points: [CGPoint], _ by: [CGSize], reach: CGFloat = 0) {
        for p in points { room = room.union(CGRect(origin: p, size: .zero)) }; room = room.insetBy(dx: -reach, dy: -reach)
        // Two points on one spot can't go different ways.
        var p: [CGPoint] = [], v: [CGSize] = []; for (a, b) in zip(points, by) where !p.contains(where: { hypot($0.x - a.x, $0.y - a.y) < 0.8 }) { p.append(a); v.append(b) }
        from = p; let n = p.count, m = n + 3; guard n > 2 else { return }
        var a = [[Double]](repeating: [Double](repeating: 0, count: m + 2), count: m)
        for i in 0..<n {
            for j in 0..<n { a[i][j] = Self.u(p[i].x - p[j].x, p[i].y - p[j].y) + (i == j ? 0.5 : 0) }
            a[i][n] = 1; a[i][n + 1] = p[i].x; a[i][n + 2] = p[i].y; a[n][i] = 1; a[n + 1][i] = p[i].x; a[n + 2][i] = p[i].y; a[i][m] = v[i].width; a[i][m + 1] = v[i].height
        }
        for c in 0..<m {
            let r = (c..<m).max { abs(a[$0][c]) < abs(a[$1][c]) }!; a.swapAt(c, r); guard abs(a[c][c]) > 1e-9 else { return }
            for k in 0..<m where k != c { let f = a[k][c] / a[c][c]; if f != 0 { for j in c..<(m + 2) { a[k][j] -= f * a[c][j] } } }
        }
        x = (0..<m).map { a[$0][m] / a[$0][$0] }; y = (0..<m).map { a[$0][m + 1] / a[$0][$0] }
    }
    func move(_ to: CGPoint) -> CGPoint {
        guard !x.isEmpty else { return to }
        let p = CGPoint(x: min(max(to.x, room.minX), room.maxX), y: min(max(to.y, room.minY), room.maxY))
        let n = from.count; var dx = x[n] + x[n + 1] * p.x + x[n + 2] * p.y, dy = y[n] + y[n + 1] * p.x + y[n + 2] * p.y
        for i in 0..<n { let k = Self.u(p.x - from[i].x, p.y - from[i].y); dx += k * x[i]; dy += k * y[i] }
        return CGPoint(x: to.x + dx, y: to.y + dy)
    }
}

/// What makes a difference for a piece as it is now. Nobody should choose something and see nothing happen,
/// and no list kept by hand knows every combination, so this looks at the drawings.
extension Garments {
    private static func look(_ d: Design) -> Data? { let k = Form.named(d.form)?.kind.group ?? .accessories; return image(sketch(d, hangs: k.hangs), group: k, scale: 3, hung: false)?.dataProvider?.data as Data? }
    /// The options of a trait that look different from each other. The one that is chosen always stays.
    public static func options(_ d: Design, _ t: Trait) -> [Option] {
        guard d.offers(t) else { return [] }
        var d = d; d.paints = [:]; d.prints = []; d.pulls = [:]
        let now = d[t]; var out: [Option] = [], seen: [Data: Int] = [:]
        for o in t.options(for: d.family) { var n = d; n[t] = o.id; guard let b = look(n) else { continue }; if let s = seen[b] { if o.id == now { out[s] = o } } else { seen[b] = out.count; out.append(o) } }
        return out.count > 1 ? out : []
    }
    /// How different two drawings are at the size of a tile in the closet: the part of the larger one that is visibly another shade, 0 to 1.
    /// Measured on one scale and from the same hanger, as they hang on a rail.
    public static func difference(_ a: Design, _ b: Design) -> Double {
        let size = 144, k = 1.2
        func seen(_ d: Design) -> [UInt8] {
            let c = CGContext(data: nil, width: size, height: size * 5 / 4, bitsPerComponent: 8, bytesPerRow: size * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            let s = sketch(d, hangs: Form.named(d.form)?.kind.group.hangs ?? false); c.translateBy(x: 0, y: CGFloat(c.height)); c.scaleBy(x: 1, y: -1)
            // The middle and the top stay where they are.
            c.translateBy(x: CGFloat(size) / 2, y: 24); c.scaleBy(x: k, y: k); s.paint(in: c)
            return Array(UnsafeRawBufferPointer(start: c.data!, count: c.bytesPerRow * c.height))
        }
        let x = seen(a), y = seen(b); var other = 0, all = 0
        for i in stride(from: 0, to: min(x.count, y.count), by: 4) where x[i + 3] > 40 || y[i + 3] > 40 { all += 1; if (0..<4).contains(where: { abs(Int(x[i + $0]) - Int(y[i + $0])) > 34 }) { other += 1 } }
        return all == 0 ? 0 : Double(other) / Double(all)
    }
    public static func extras(_ d: Design, _ a: Area) -> [Extra] {
        guard !a.extras.isEmpty else { return [] }
        var d = d; d.paints = [:]; d.prints = []; d.pulls = [:]; let was = look(d)
        return a.extras.filter { e in var n = d; n.set(e, !d.has(e)); return look(n) != was }
    }
    /// The parts of an area that can be seen and painted.
    public static func parts(_ d: Design, _ a: Area) -> [Part] {
        var d = d; d.prints = []; d.pulls = [:]; let k = Form.named(d.form)?.kind.group.hangs ?? false, seen = sketch(d, hangs: k).parts, was = look(d)
        return a.parts.filter { p in guard seen.contains(p) else { return false }; var n = d, q = d.paint(p); q.color = q.color.lightness > 50 ? .named("purple") : .named("mint"); n.paints[p.rawValue] = q; return look(n) != was }
    }
    /// Where a new print goes, and how large it is at first: on the fabric, whatever shape that has.
    public static func printSpot(_ d: Design) -> (x: Double, y: Double, size: Double) {
        let usual: (x: Double, y: Double, size: Double) = switch d.family {
        case .upper: d[.closing] == "none" || d[.closing] == "half" ? (0, d[.length] == "crop" ? 26 : 32, 16) : (12, 26, 8)
        case .dress, .overall: (0, 28, 12); case .trousers: (13, 44, 9); case .skirt: (0, 28, 14); case .drape: (0, 36, 16); case .bag: (0, 6, 10); case .hat: (0, -3, 6)
        case .tie: (0, 6, 4); case .brief: (0, 0, 7); case .scarf: (0, 2, 8); default: (0, 6, 9)
        }
        var d = d; d.prints = []; d.pulls = [:]
        guard let p = sketch(d, hangs: false).layers.first(where: { $0.part == .body && $0.line == nil })?.path else { return usual }
        func room(_ x: CGFloat, _ y: CGFloat) -> CGFloat { var r: CGFloat = 0; while r < 20, (0..<8).allSatisfy({ let a = CGFloat($0) * .pi / 4; return p.contains(CGPoint(x: x + cos(a) * (r + 0.5), y: y + sin(a) * (r + 0.5))) }) { r += 0.5 }; return r }
        if room(usual.x, usual.y) >= usual.size * 0.35 { return usual }
        let b = p.boundingBox; var best = (x: b.midX, y: b.midY, r: CGFloat(0))
        for i in 1..<12 { for j in 1..<12 { let x = b.minX + b.width * CGFloat(i) / 12, y = b.minY + b.height * CGFloat(j) / 12, r = room(x, y); if r > best.r + 0.4 { best = (x, y, r) } } }
        return (best.x, best.y, max(min(best.r * 1.5, usual.size), 2))
    }
}
