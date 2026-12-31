import CoreGraphics
import Foundation
import Model

/// The measures of everything with shoulders, from the middle to one side, in centimeters.
struct Frame {
    var s: CGFloat, c: CGFloat, w: CGFloat, h: CGFloat, l: CGFloat, nw: CGFloat, ay: CGFloat
    /// Where a waist is.
    var wy: CGFloat = 41
    /// How far down the shoulder ends. A dropped one lies on the arm.
    var sy: CGFloat = 4.6, isDropped = false
    init(_ d: Design) {
        (s, c, w, h, ay) = switch d[.fit] { case "slim": (20, 22.6, 19.4, 22, 20.6); case "loose": (22.8, 27.6, 27.6, 27.4, 22.8)
            // As wide at the hem as under the arms, with straight shoulders; and large all over, falling off them.
            case "boxy": (26, 30.4, 30.6, 30.6, 22.6); case "oversized": (28.4, 33, 33, 32, 28.4); default: (21, 25, 24.4, 25, 21) }
        nw = 8.5; l = 41; if d[.fit] == "oversized" { sy = 6.6 } else if d[.fit] == "boxy" { sy = 3.8 }
        let k = Form.named(d.form)?.kind ?? .other, thick = d.paint.fabric
        // What goes over other clothes needs more room, and down needs the most.
        let more: CGFloat = (k.group == .layers ? 1.2 : 0) + (thick == .puffer ? 1.8 : thick == .fur || thick == .teddy ? 1 : 0); s += more * 0.7; c += more; w += more; h += more
        if d.family == .upper {
            l = switch d[.length] { case "ribs": 36; case "crop": 44; case "waist": 54; case "long": 76; case "thigh": 90; case "knee": 106; case "calf": 122; case "floor": 138; default: 66 }
            if d[.fit] == "oversized", l > 50, l < 80 { l += l < 70 ? 11 : 6 }
            if l > 70 { h += (l - 66) * (d[.hem] == "split" ? 0.05 : 0.1) }
            if l < 50 { h = max(w, c - 2.4) } else if l < 60 { h = (h + w) / 2 }
            if ["ribbed", "gathered", "elastic"].contains(d[.hem]) { h *= 0.94 } else if d[.hem] == "tied" { h *= 0.92 }
        }
        if d.family == .dress { wy = d[.waist] == "empire" ? 30 : d[.waist] == "low" ? 55 : 41; l = wy; if d[.fit] == "slim" { w = 18.4 } else { w -= 2 }; h = w; if d[.waist] == "empire" { w = 20.4; h = 20.4 } }
        if d.family == .overall { wy = 43; l = 44; h = w }
        if d[.shoulders] == "dropped" { isDropped = true; s = c + 2.4; sy += 4; ay += 3; if l < 40 { ay = min(ay, 26) } }
    }
}

extension Design {
    /// Straps instead of sleeves that are set in.
    var isStrappy: Bool { ["thin", "halter", "strapless", "wide"].contains(self[.shoulders]) }
    var hasSleeves: Bool { !isStrappy && self[.sleeve] != "none" }
    var hasLapels: Bool { ["notch", "peak", "shawl"].contains(self[.collar]) }
    /// A band around the neck, thin or thick.
    var hasBand: Bool { ["fine", "rib", "thick"].contains(self[.collar]) }
    var hasShirtCollar: Bool { ["shirt", "buttondown", "wing"].contains(self[.collar]) }
    /// Under a collar or a hood, how wide a round neck is can't be seen.
    var neck: String { let n = self[.neck]; return ["tight", "wide"].contains(n) && (hasShirtCollar || ["polo", "stand", "funnel", "round", "bow"].contains(self[.collar]) || !["", "none"].contains(self[.hood])) ? "round" : n }
    /// How far down the neck goes in the middle.
    var neckDepth: CGFloat {
        if self[.waist] == "bib" { return 15 }
        let deep: CGFloat = switch neck { case "tight": 4.4; case "wide": 11; case "shallow": 11.4; case "v": 17.6; case "deep": 32; case "scoop": 14.4; case "square": 12.6; case "boat": 4.4; case "sweetheart": 16.5; case "high", "mock": 0; case "cowl": 15; case "wrap": 27; default: 7.6 }
        if hasLapels { return family == .dress ? 24 : self[.neck] == "deep" ? 37 : 27 }
        if self[.collar] == "camp" { return 15 }
        if hasShirtCollar || ["polo", "stand", "funnel", "round", "bow"].contains(self[.collar]) || self[.hood] != "none" { return min(deep, neck == "round" ? 7.6 : deep) }
        return deep
    }
}

extension Tailor {
    /// The neckline from the middle to the shoulder, and how wide it is there.
    private func neckline(_ f: Frame) -> (cut: String, nw: CGFloat) {
        let n = f.nw, y = d.neckDepth
        if d.hasLapels || d[.collar] == "camp" { return ("M 0 \(y) L \(n) 0", n) }
        return switch d.neck {
        case "tight": ("M 0 4.4 C 4.6 4.4 6.8 2.4 7.4 -0.2", 7.4); case "wide": ("M 0 11 C 8.4 11 12.8 6.4 13.4 1", 13.4); case "shallow": ("M 0 11.4 L 7.6 -0.2", 7.6)
        case "v": ("M 0 17.6 L \(n) 0", n); case "deep": ("M 0 32 C 3 19 \(n - 1) 8 \(n) 0", n); case "wrap": ("M 0 27 C 3.4 17 \(n - 0.8) 8 \(n) 0", n)
        case "scoop": ("M 0 14.4 C \(n * 0.8) 14.4 \(n * 1.12) 8 \(n + 2) 0.4", n + 2); case "cowl": ("M 0 15 C \(n * 0.7) 14.6 \(n * 1.1) 8 \(n + 2) 0.4", n + 2)
        case "square": ("M 0 12.6 L \(n + 0.6) 12.6 L \(n + 1.6) 0.4", n + 1.6); case "boat": ("M 0 4.4 C \(n * 0.9) 4.4 \(n + 4) 3.4 \(n + 7) 1.2", n + 7)
        case "sweetheart": ("M 0 16.5 C 1.4 12 7 10.4 \(n + 1.4) 12.8 L \(n + 2) 0.4", n + 2); case "high", "mock": ("M 0 0 L \(n) 0", n)
        default: ("M 0 7.6 C \(n * 0.62) 7.6 \(n * 0.95) 4 \(n) 0", n)
        }
    }
    /// The same without shoulders: from the middle to (x, y), where a strap or the arm begins.
    private func bust(_ x: CGFloat, _ y: CGFloat) -> String {
        switch d[.neck] {
        case "shallow": "M 0 \(y + 5) L \(x) \(y)"; case "v", "wrap": "M 0 \(y + 9) L \(x) \(y)"; case "deep": "M 0 \(y + 18) C 2 \(y + 9) \(x - 3) \(y + 4) \(x) \(y)"; case "square", "boat", "high", "mock": "M 0 \(y + 0.6) L \(x) \(y)"
        case "sweetheart": "M 0 \(y + 5) C 1.4 \(y + 0.4) \(x * 0.45) \(y - 3.4) \(x * 0.72) \(y - 2) C \(x * 0.86) \(y - 1.4) \(x * 0.95) \(y - 0.6) \(x) \(y)"
        case "cowl": "M 0 \(y + 8) C 4 \(y + 8) \(x - 2) \(y + 4) \(x) \(y)"; case "scoop": "M 0 \(y + 5.4) C \(x * 0.6) \(y + 5.4) \(x * 0.9) \(y + 3) \(x) \(y)"; default: "M 0 \(y + 2.6) C \(x * 0.5) \(y + 2.6) \(x * 0.8) \(y + 1.4) \(x) \(y)"
        }
    }

    /// How the seam of a sleeve bends: in around the shoulder, or nearly straight where it lies on the arm.
    private func armhole(_ f: Frame) -> (CGPoint, CGPoint) { f.isDropped ? (CGPoint(x: f.s - 0.2, y: f.sy + 6), CGPoint(x: f.c + 0.6, y: f.ay - 7)) : (CGPoint(x: f.s - 1.6, y: f.sy + 4.4), CGPoint(x: f.c - 3.6, y: f.ay - 6)) }
    /// From the neck over the shoulder to under the arm.
    private func top(_ f: Frame) -> (right: String, left: String?) {
        let (cut, n) = neckline(f), c = f.c, ay = f.ay
        switch d[.shoulders] {
        case "wide": return ("\(cut) L \(n + 5.4) 1.6 C \(n + 4.6) 10 \(c - 5) 18 \(c) \(ay + 1)", nil)
        case "thin": let x = min(f.nw + 1.6, c - 8); return ("\(bust(x, 12.6)) C \(x + 3) 13.4 \(c - 4) \(ay - 2.4) \(c) \(ay)", nil)
        case "strapless": return ("\(bust(c - 3, 14.6)) L \(c - 0.6) \(ay - 5) L \(c) \(ay)", nil)
        case "halter":
            let neck: String = switch d[.neck] { case "shallow": "M 0 11 L \(f.nw - 3.4) -1.6"; case "v", "deep", "wrap", "sweetheart", "cowl": "M 0 \(d[.neck] == "deep" ? 28 : 18) L \(f.nw - 3.4) -1.6"; case "scoop", "square": "M 0 10 C 4 10 \(f.nw - 3.6) 5 \(f.nw - 3.2) -1.6"; default: "M 0 1.6 C 3 1.4 \(f.nw - 3.4) 0.4 \(f.nw - 2.8) -1.6" }
            return ("\(neck) L \(f.nw - 0.2) -1.8 C \(f.nw + 1) 7 \(c - 7) 16 \(c) \(ay)", nil)
        case "one":
            let right = "M 0 8.4 C 4 5.4 \(f.nw) 2.8 \(f.nw + 2.4) 0.2" + (d.hasSleeves ? " L \(f.s) \(f.sy) C \(f.s - 1.6) \(f.sy + 4.4) \(c - 3.6) 15 \(c - 0.6) \(ay)" : " L \(f.nw + 7) 1.8 C \(f.nw + 5.6) 10 \(c - 5) 18 \(c) \(ay)")
            return (right, "M 0 8.4 C 5 12 \(c - 8) \(ay - 5) \(c - 1) \(ay - 3) L \(c) \(ay)")
        case "off": return ("M 0 14 C 8 14 \(c - 8) 13.4 \(c - 2.4) 12 L \(c - 0.6) \(ay)", nil)
        default:
            if !d.hasSleeves { if f.isDropped { return ("\(cut) L \(f.s - 4.4) \(f.sy - 2.4) C \(f.s - 6) \(f.sy + 5) \(c - 5) \(ay - 5) \(c) \(ay)", nil) }
                return ("\(cut) L \(f.s - 3) 3.2 C \(f.s - 5.4) 11 \(c - 4.4) \(ay - 2.6) \(c) \(ay)", nil) }
            let (a, b) = armhole(f); return ("\(cut) L \(f.s) \(f.sy) C \(a.x) \(a.y) \(b.x) \(b.y) \(c - 0.6) \(ay)", nil)
        }
    }

    // MARK: Sleeves

    struct Arm { var path: CGPath, out: CGPoint, inn: CGPoint, dir: CGPoint, length: CGFloat }
    private func arm(_ f: Frame) -> Arm? {
        guard d.hasSleeves else { return nil }
        let off = d[.shoulders] == "off", s = off ? f.c - 2.4 : f.s, y0: CGFloat = off ? 12 : f.sy, dy: CGFloat = off ? 5 : f.ay - 21, u = CGPoint(x: f.c - 0.6, y: f.ay)
        // The far and the near end of the sleeve, from the shoulder.
        var (o, i): (CGPoint, CGPoint) = switch d[.sleeve] {
        case "cap": (CGPoint(x: 7.4, y: 11.4), CGPoint(x: 2.4, y: 17.4)); case "elbow": (CGPoint(x: 16.4, y: 36), CGPoint(x: 7.4, y: 39.4)); case "three": (CGPoint(x: 16.6, y: 48), CGPoint(x: 8.2, y: 50.4))
        case "long": (CGPoint(x: 15.6, y: 60), CGPoint(x: 8.4, y: 61.4)); case "extra": (CGPoint(x: 15.2, y: 68), CGPoint(x: 7.8, y: 69.4)); default: (CGPoint(x: 13.4, y: 21.4), CGPoint(x: 5, y: 26.8))
        }
        let isCap = d[.sleeve] == "cap", isShort = isCap || d[.sleeve] == "short", shape = d[.arm]
        let wide = d[.fit] == "boxy", large = d[.fit] == "oversized"
        // Short sleeves of something square stand off, those of something large reach the elbow.
        if d[.sleeve] == "short" { if wide { o = CGPoint(x: 13.4, y: 17.6); i = CGPoint(x: 7, y: 26.4) } else if large { o = CGPoint(x: 13.6, y: 24.6); i = CGPoint(x: 4, y: 30) } }
        if f.isDropped { o.x *= 0.72; i.x *= 0.72; if d[.sleeve] == "short" { o.y += 1.6; i.y += 1.6 } }
        if d[.cuff] == "rolled", shape != "kimono", !isCap { let t: CGFloat = isShort ? 0.2 : 0.12; o.x -= o.x * t; o.y -= o.y * t; i.x -= i.x * t * 0.6; i.y -= i.y * t }
        o.x += s; i.x += s; o.y += dy; i.y += dy
        if shape == "kimono" {
            let drop: CGFloat = d[.sleeve] == "long" || d[.sleeve] == "extra" ? 52 : isShort ? 30 : 40, reach: CGFloat = isShort ? 13 : 20
            let p = curve("M \(s) \(y0) L \(s + reach) \(y0 + 8) L \(s + reach + 2.6) \(drop - 3) C \(s + reach + 2.4) \(drop) \(s + reach) \(drop + 0.6) \(s + reach - 3) \(drop + 0.8) L \(s + 5) \(drop + 1.6) L \(u.x) \(u.y + 7) L \(u.x) \(u.y) C \(u.x - 3) \(u.y - 6) \(s - 1.6) \(y0 + 4.4) \(s) \(y0) Z")
            return Arm(path: p, out: CGPoint(x: s + reach + 2.6, y: drop - 3), inn: CGPoint(x: s + reach - 0.6, y: drop + 0.6), dir: CGPoint(x: 0.06, y: 1), length: drop)
        }
        let mid = CGPoint(x: (o.x + i.x) / 2, y: (o.y + i.y) / 2), from = CGPoint(x: (s + u.x) / 2, y: (y0 + u.y) / 2), length = max(hypot(mid.x - from.x, mid.y - from.y), 1), dir = CGPoint(x: (mid.x - from.x) / length, y: (mid.y - from.y) / length), n = CGPoint(x: dir.y, y: -dir.x)
        let room: CGFloat = switch shape { case "slim": 0.8; case "wide": 1.7; case "bell": 2.1; case "flutter": 1.7; case "balloon": 0.86; case "puff": 0.98; default: 1 }
        let k = room * (wide ? 1.12 : large || f.s > 24 ? 1.16 : 1)
        o = CGPoint(x: mid.x + (o.x - mid.x) * k, y: mid.y + (o.y - mid.y) * k); i = CGPoint(x: mid.x + (i.x - mid.x) * k, y: mid.y + (i.y - mid.y) * k)
        // Never into the body.
        if !isCap, i.x < u.x + 0.6 { let x = u.x + 0.6 - i.x; i.x += x; o.x += x * 0.6 }
        let a = length * 0.46
        func at(_ p: CGPoint, _ along: CGFloat, _ side: CGFloat) -> String { "\(p.x + dir.x * along + n.x * side) \(p.y + dir.y * along + n.y * side)" }
        let shoulder = CGPoint(x: s, y: y0), outer: String, inner: String
        switch shape {
        case "balloon": outer = "C \(at(shoulder, length * 0.25, 7)) \(at(o, -length * 0.1, 11)) \(o.x) \(o.y)"; inner = "C \(at(i, -length * 0.06, -5)) \(at(u, length * 0.4, 0)) \(u.x) \(u.y)"
        case "puff":
            // Full at the shoulder, then narrow.
            if isShort || d[.sleeve] == "elbow" { outer = "C \(s + 3) \(y0 - 6) \(at(o, -length * 0.35, 10)) \(o.x) \(o.y)"; inner = "C \(at(i, -length * 0.2, -3)) \(u.x + 2) \(u.y + 3) \(u.x) \(u.y)" }
            else { outer = "C \(s + 4) \(y0 - 6.4) \(s + 15) \(y0 + 5) \(s + 14) \(y0 + 18) C \(s + 13.6) \(y0 + 26) \(at(o, -a, 0.4)) \(o.x) \(o.y)"; inner = "C \(at(i, -a, 0)) \(u.x + 4) \(u.y + 12) \(u.x) \(u.y)" }
        case "bell": let q = CGPoint(x: mid.x - dir.x * length * 0.42 + n.x * 4, y: mid.y - dir.y * length * 0.42 + n.y * 4), r = CGPoint(x: mid.x - dir.x * length * 0.36 - n.x * 4, y: mid.y - dir.y * length * 0.36 - n.y * 4)
            outer = "C \(s + 5) \(y0 + 3) \(q.x) \(q.y - length * 0.2) \(q.x) \(q.y) C \(at(q, length * 0.16, 0.4)) \(at(o, -length * 0.14, -2)) \(o.x) \(o.y)"; inner = "C \(at(i, -length * 0.14, 2.4)) \(at(r, length * 0.12, 0)) \(r.x) \(r.y) L \(u.x) \(u.y)"
        case "batwing": outer = "C \(s + 7) \(y0 + 4) \(at(o, -a, 2)) \(o.x) \(o.y)"; inner = "C \(at(i, -length * 0.4, -1)) \(f.c + 5) \(f.wy + 4) \(f.c - 0.4) \(f.wy + 6) L \(u.x - 3) \(u.y)"
        default: outer = "C \(s + (isShort ? 4.4 : 7)) \(y0 + (isShort ? 2 : 3.4)) \(at(o, -a, shape == "slim" ? 0.6 : 1.4)) \(o.x) \(o.y)"; inner = "C \(at(i, -a * 0.8, 0)) \(u.x + 1.6) \(u.y + min(a, 8) * 0.6) \(u.x) \(u.y)"
        }
        // A wavy end for what falls loose.
        let end = shape == "flutter" ? "Q \(at(CGPoint(x: o.x * 0.75 + i.x * 0.25, y: o.y * 0.75 + i.y * 0.25), 3, 0)) \(mid.x) \(mid.y) Q \(at(CGPoint(x: o.x * 0.25 + i.x * 0.75, y: o.y * 0.25 + i.y * 0.75), 3, 0)) \(i.x) \(i.y)" : shape == "bell" ? "Q \(at(mid, 3.4, 0)) \(i.x) \(i.y)" : "L \(i.x) \(i.y)"
        // Raglan sleeves go on to the neck.
        let hole = armhole(f)
        let back = d[.shoulders] == "raglan" ? "C \(u.x - 4) \(u.y - 7) \(f.nw + 5) 8 \(f.nw) 0 Z" : off || d[.shoulders] == "one" ? "C \(u.x - 3) \(u.y - 6) \(s - 1.6) \(y0 + 4.4) \(s) \(y0) Z" : "C \(hole.1.x) \(hole.1.y) \(hole.0.x) \(hole.0.y) \(s) \(y0) Z"
        return Arm(path: curve("M \(d[.shoulders] == "raglan" ? "\(f.nw) 0 L \(s) \(y0)" : "\(s) \(y0)") \(outer) \(end) \(inner) \(back)"), out: o, inn: i, dir: dir, length: length)
    }
    func sleeveEnd(_ f: Frame) -> CGPoint? { arm(f).map { CGPoint(x: ($0.out.x + $0.inn.x) / 2, y: ($0.out.y + $0.inn.y) / 2) } }
    private mutating func sleeves(_ a: Arm, _ f: Frame) {
        let first = layers.count; defer { for n in first..<layers.count { layers[n].isArm = true } }
        let isLong = !["cap", "short"].contains(d[.sleeve]), turn: CGFloat = isLong ? -6 : -18, only: [CGPath] = d[.shoulders] == "one" ? [a.path] : [a.path, a.path.flipped]
        for (n, p) in only.enumerated() { cloth(p, .sleeves, folds: false, turn: n == 0 ? turn : -turn) }
        shade(a.path, d.paint(.sleeves).color, .sleeves, amount: 0.07)
        func twice(_ p: CGPath) -> CGPath { only.count == 1 ? p : p + p.flipped }
        func back(_ p: CGPoint, _ by: CGFloat, _ side: CGFloat = 0) -> String { "\(p.x - a.dir.x * by + a.dir.y * side) \(p.y - a.dir.y * by - a.dir.x * side)" }
        let o = a.out, i = a.inn
        if d[.arm] == "balloon" || d[.arm] == "puff" { let m = CGMutablePath(); for t in [0.25, 0.5, 0.75] as [CGFloat] { let x = o.x + (i.x - o.x) * t, y = o.y + (i.y - o.y) * t; if d[.arm] == "balloon" || !isLong { m.addPath(curve("M \(x) \(y) L \(back(CGPoint(x: x, y: y), min(a.length * 0.24, 7), 1))")) }; if d[.arm] == "puff" { m.addPath(curve("M \(f.s - 1 + t * 0.6) \(6 + t * 9) L \(f.s + 5 - t) \(5 + t * 11)")) } }; line(twice(m), ink(.sleeves), .sleeves, alpha: 0.6, clip: nil) }
        // The end of the sleeve.
        func band(_ depth: CGFloat, _ wide: CGFloat = 0) -> CGPath { curve("M \(back(o, depth, wide)) L \(back(o, 0, wide)) L \(back(i, 0, -wide)) L \(back(i, depth, -wide)) Z") }
        guard d[.arm] != "kimono" else { line(twice(curve("M \(o.x - 4) \(o.y - 40 > 14 ? 16 : 16) L \(o.x - 3) \(o.y + 2)")), ink(.sleeves), .sleeves, alpha: 0.4, clip: twice(a.path)); return }
        switch d[.cuff] {
        case "ribbed": for p in only.count == 1 ? [band(5)] : [band(5), band(5).flipped] { cloth(p, .cuffs, folds: false) }; let m = CGMutablePath(); for t in stride(from: 0.2, to: 0.95, by: 0.2) { let p = CGPoint(x: o.x + (i.x - o.x) * t, y: o.y + (i.y - o.y) * t); m.addPath(curve("M \(back(p, 0.8)) L \(back(p, 4.2))")) }; line(twice(m), ink(.cuffs), .cuffs, alpha: 0.5)
        case "button": for p in only.count == 1 ? [band(5.4, 0.3)] : [band(5.4, 0.3), band(5.4, 0.3).flipped] { cloth(p, .cuffs, folds: false) }; let q = CGPoint(x: i.x + (o.x - i.x) * 0.35, y: i.y + (o.y - i.y) * 0.35); fill(twice(dot(q.x - a.dir.x * 2.7, q.y - a.dir.y * 2.7, 0.8)), d.paint(.closing).color, .closing)
        case "turned": for p in only.count == 1 ? [band(5.6, 1)] : [band(5.6, 1), band(5.6, 1).flipped] { cloth(p, .cuffs, folds: false) }; line(twice(curve("M \(back(o, 2.8, 1)) L \(back(i, 2.8, -1))")), ink(.cuffs), .cuffs, alpha: 0.6)
        case "rolled": for p in only.count == 1 ? [band(5.4, 1.5)] : [band(5.4, 1.5), band(5.4, 1.5).flipped] { cloth(p, .cuffs, folds: false) }; line(twice(curve("M \(back(o, 1.8, 1.5)) L \(back(i, 1.8, -1.5)) M \(back(o, 3.6, 1.5)) L \(back(i, 3.6, -1.5))")), ink(.cuffs), .cuffs)
        case "raw": fringe(twice(curve("M \(back(o, 0.2)) L \(back(i, 0.2))")), length: 1.7, part: .sleeves, step: 1.1)
        case "gathered": let m = CGMutablePath(); m.addPath(curve("M \(back(o, 2.6)) L \(back(i, 2.6))")); for t in stride(from: 0.15, to: 0.95, by: 0.18) { let p = CGPoint(x: o.x + (i.x - o.x) * t, y: o.y + (i.y - o.y) * t); m.addPath(curve("M \(back(p, 1.4)) L \(back(p, 5.6))")) }; line(twice(m), ink(.sleeves), .sleeves, alpha: 0.8)
        case "lace": let p = Self.scallops(from: o, to: i, 3.4); for q in only.count == 1 ? [p] : [p, p.flipped] { cloth(q, .trim, folds: false) }
        case "fur": let p = band(7, 1.6).fluffy(2.4, 2); for q in only.count == 1 ? [p] : [p, p.flipped] { cloth(q, .cuffs, folds: false) }
        default: if !["bell", "flutter"].contains(d[.arm]) || d.has(.piping) { line(twice(curve("M \(back(o, 2.2)) L \(back(i, 2.2))")), ink(.sleeves), .sleeves, alpha: 0.5) }
        }
        if d.has(.elbows), isLong { let q = CGPoint(x: (f.s + o.x) / 2 + 3.4, y: 4.6 + (o.y - 4.6) * 0.58), p = CGPath(ellipseIn: CGRect(x: q.x - 3.4, y: q.y - 5.4, width: 6.8, height: 10.8), transform: nil); let clip = twice(a.path); let two = twice(p); fill(two, d.paint(.elbows).color, .elbows, clip: clip); line(two, ink(.elbows), .elbows, clip: clip) }
        if d.has(.sidestripe) { stripes(twice(curve("M \(f.s - 0.6) 5 C \(f.s + 7) 9 \(back(o, a.length * 0.45, -2.4)) \(back(o, 0, -2.6))")), twice(a.path)) }
        if d.has(.reflective), isLong { let p = CGPoint(x: o.x, y: o.y); line(twice(curve("M \(back(p, a.length * 0.4, 3)) L \(back(i, a.length * 0.4, -3))")), Tint(hex: 0xD9DCDC), .trim, width: 2.6, clip: twice(a.path)) }
        if d.has(.fringe), isLong { fringe(twice(curve("M \(f.s + 2) 12 C \(f.s + 5) 20 \(i.x) \(i.y - 24) \(i.x - 0.6) \(i.y - 6)")), length: 8, part: .sleeves) }
    }
    mutating func stripes(_ p: CGPath, _ clip: CGPath) { let t = d.paint(.trim).color; line(p, t, .trim, width: 3.4, clip: clip); line(p, d.paint.color, .trim, width: 0.9, clip: clip) }
    /// Threads hanging from a line.
    mutating func fringe(_ p: CGPath, length: CGFloat, part: Part, step: CGFloat = 1.5) {
        let m = CGMutablePath(), one = p.mutableCopy()!
        for ring in one.rings(step) { for (n, q) in ring.enumerated() { m.move(to: q); m.addLine(to: CGPoint(x: q.x + (Self.chance(n, 9) - 0.5) * 1.2, y: q.y + length * (0.85 + Self.chance(n, 5) * 0.25))) } }
        let t = d.paint(part).color; line(m, Pen.ink(for: t), part, width: 1.15); line(m, t, part, width: 0.6)
    }
    /// A row of small arcs along a line.
    static func scallops(from a: CGPoint, to b: CGPoint, _ size: CGFloat) -> CGPath {
        let l = hypot(b.x - a.x, b.y - a.y), n = max(Int((l / size).rounded()), 1), dx = (b.x - a.x) / l, dy = (b.y - a.y) / l, side: CGFloat = dx < 0 ? 1 : -1, m = CGMutablePath(), up = CGPoint(x: -dy * side, y: dx * side)
        // `up` points away from where the arcs hang.
        m.move(to: CGPoint(x: a.x + up.x * size * 0.7, y: a.y + up.y * size * 0.7)); m.addLine(to: a)
        for i in 1...n { let p = CGPoint(x: a.x + dx * l * (CGFloat(i) - 0.5) / CGFloat(n), y: a.y + dy * l * (CGFloat(i) - 0.5) / CGFloat(n)), q = CGPoint(x: a.x + dx * l * CGFloat(i) / CGFloat(n), y: a.y + dy * l * CGFloat(i) / CGFloat(n)); m.addQuadCurve(to: q, control: CGPoint(x: p.x - up.x * size * 0.9, y: p.y - up.y * size * 0.9)) }
        m.addLine(to: CGPoint(x: b.x + up.x * size * 0.7, y: b.y + up.y * size * 0.7)); m.closeSubpath(); return m
    }

    // MARK: The body

    /// The hem from (h, y) to the middle.
    private func hem(_ h: CGFloat, _ y: CGFloat, _ kind: String, left: Bool = false) -> String {
        switch kind {
        case "curved": "C \(h - 4) \(y + 4.8) \(h - 9) \(y + 6) \(h - 13) \(y + 6) L 0 \(y + 6)"
        case "points": "L \(h * 0.42) \(y + 6.4) L 0 \(y + 0.6)"
        case "tied": "C \(h * 0.7) \(y - 0.6) \(h * 0.34) \(y - 3) 2 \(y - 5) L 0 \(y - 5)"
        case "sideknot": left ? "C \(h * 0.6) \(y + 1.6) \(h * 0.3) \(y + 1.4) 0 \(y + 0.6)" : "C \(h * 0.86) \(y - 8.4) \(h * 0.4) \(y - 1) 0 \(y + 0.6)"
        case "elastic": Self.puckers(h, y)
        case "slanted": left ? "L 0 \(y)" : "L 0 \(y)"
        case "highlow": "C \(h * 0.7) \(y - 2) \(h * 0.4) \(y - 11) 0 \(y - 12)"
        default: "C \(h * 0.6) \(y + 1.1) \(h * 0.3) \(y + 1.1) 0 \(y + 1.1)"
        }
    }

    mutating func upper() {
        let f = Frame(d), family = d.family, one = family != .upper && d[.waist] == "none", bib = d[.waist] == "bib"
        under(f)
        if d[.shoulders] == "thin" || bib { if !bib { let x = min(f.nw + 1.6, f.c - 8); cord(curve("M \(-x) 13.4 C \(-x + 0.6) 8 \(-x + 1) 3 \(-x + 2) 0 M \(x) 13.4 C \(x - 0.6) 8 \(x - 1) 3 \(x - 2) 0"), .body, width: 1.4) } }
        let kind = d[.hem], end = f.l, tops = bib ? bibTop() : top(f)
        // Longer behind: the back is seen under the front.
        if family == .upper, kind == "highlow" { cloth(both("M 0 \(end - 20) L \(f.h - 1) \(end - 20) L \(f.h) \(end) C \(f.h * 0.8) \(end + 7) \(f.h * 0.4) \(end + 9) 0 \(end + 9)"), .lining, folds: false) }
        // Open at the sides: the back hangs a little lower and shows in the slits.
        let slit = min(22, max((end - 40) * 0.42, 5))
        if family == .upper, kind == "split" { cloth(both("M 0 \(end - slit - 6) L \(f.h - 1) \(end - slit - 6) L \(f.h + 0.8) \(end + 3) C \(f.h * 0.6) \(end + 4.2) \(f.h * 0.3) \(end + 4.4) 0 \(end + 4.4)"), .lining, folds: false) }
        // The inside of the back, seen through the neck.
        if !d.isStrappy, !["one", "off"].contains(d[.shoulders]), !bib, d.neckDepth > 0 { let (cut, n) = neckline(f); fill(curve("M \(-n) 0 C \(-n * 0.6) 3 \(n * 0.6) 3 \(n) 0 L \(n) 40 L \(-n) 40 Z"), d.paint(.lining).color, .lining, clip: both(cut + " L \(n) -1 L 0 -1")); line(curve("M \(-n) 0 C \(-n * 0.6) 3 \(n * 0.6) 3 \(n) 0"), ink(.lining), .lining) }
        else if d[.shoulders] == "wide", d.neckDepth > 0 { let (cut, n) = neckline(f); fill(curve("M \(-n) 0.4 C \(-n * 0.7) 7 \(n * 0.7) 7 \(n) 0.4 L \(n) 34 L \(-n) 34 Z"), d.paint(.lining).color, .lining, clip: both(cut + " L \(n) -1 L 0 -1")); line(curve("M \(-n) 0.4 C \(-n * 0.7) 7 \(n * 0.7) 7 \(n) 0.4"), ink(.lining), .lining) }
        else if ["thin", "strapless"].contains(d[.shoulders]) || bib { let x: CGFloat = bib ? 12 : d[.shoulders] == "thin" ? 10 : f.c - 4, y: CGFloat = bib ? 15 : 13; fill(curve("M \(-x) \(y + 1) C \(-x * 0.4) \(y - 1) \(x * 0.4) \(y - 1) \(x) \(y + 1) L \(x) 24 L \(-x) 24 Z"), d.paint(.lining).color, .lining) }
        let arm = bib ? nil : arm(f), raglan = d[.shoulders] == "raglan"
        if let arm, !raglan { sleeves(arm, f) }
        if family != .upper, !one { below(f) }

        // The body itself.
        let out: CGPath
        if one {
            let side = "C \(f.c - 0.2) \(f.ay + 8) \(f.w + 0.6) \(f.wy - 8) \(f.w) \(f.wy) "
            // Wide and straight, it falls from under the arms without a waist.
            if family == .dress, d[.skirt] == "straight", d[.fit] != "slim", ["straight", "slit"].contains(d[.hem]) { let k = Skirt(d, waist: f.w, at: f.wy), fall = "C \(f.c) \(f.ay + 16) \(f.c + 1) \(k.end - 30) \(f.c + 1.4) \(k.end) \(k.hem)"; out = both(tops.right + " " + fall, left: tops.left.map { $0 + " " + fall }) }
            else if family == .dress { let k = Skirt(d, waist: f.w, at: f.wy); out = both(tops.right + " " + side + k.side + " " + k.hem, left: tops.left.map { $0 + " " + side + k.side + " " + k.hem } ?? (k.left.map { tops.right + " " + side + $0 })) ; if let b = k.behind { cloth(b, .lining, folds: false) } }
            else { let g = Legs(d, waist: f.w, at: f.wy, onto: true); out = both(tops.right + " " + side + g.right, left: tops.left.map { $0 + " " + side + g.right }) }
        } else {
            let waisted = "C \(f.c - 0.2) \(f.ay + 8) \(f.w + 0.4) \(f.wy - 8) \(f.w) \(f.wy)"
            var down: String, left: String?, close = kind
            if bib { down = "L \(f.w) \(f.wy)"; close = "straight" }
            else if family != .upper { down = "C \(f.c - 0.2) \(f.ay + (f.wy - f.ay) * 0.5) \(f.h + 0.4) \(end - (end - f.ay) * 0.3) \(f.h) \(end)"; close = "straight" }
            else if kind == "legs" { down = "\(waisted) C \(f.w + 1) 49 \(f.h + 0.6) 54 \(f.h) 58 C 14 62 7 68 4.4 79 L 0 79.4"; close = "" }
            else if end < 50 { down = "C \(f.c) \(min(f.ay + 8, end - 6)) \(f.h) \(end - 8) \(f.h) \(kind == "sideknot" ? end - 9 : end)"; if kind == "sideknot" { left = "C \(f.c) \(min(f.ay + 8, end - 6)) \(f.h) \(end - 8) \(f.h) \(end)" } }
            else if kind == "sideknot" { let on = "\(waisted) C \(f.w + 0.3) \(f.wy + (end - f.wy) * 0.4) \(f.h) \(end - (end - f.wy) * 0.4)"; down = "\(on) \(f.h - 1.4) \(end - 9)"; left = "\(on) \(f.h) \(end)" }
            else if kind == "peplum" { down = "\(waisted) C \(f.w + 5) \(f.wy + 5) \(f.w + 9) \(f.wy + 12) \(f.w + 10) \(max(end, f.wy + 14))"; close = "wave" }
            else if kind == "gathered" || kind == "elastic" { down = "\(waisted) C \(f.w + 1.4) \(end - 9) \(f.h + 3) \(end - 7) \(f.h) \(end - 1)" }
            else { down = "\(waisted) C \(f.w + 0.3) \(f.wy + (end - f.wy) * 0.4) \(f.h) \(end - (end - f.wy) * 0.3) \(f.h) \(kind == "slanted" ? end + 7 : end)" }
            if kind == "split", family == .upper { down = "\(end < 50 ? "C \(f.c) \(min(f.ay + 8, end - 6)) \(f.h) \(end - 12)" : "\(waisted) C \(f.w + 0.3) \(f.wy + (end - f.wy) * 0.3) \(f.h) \(end - slit - 4)") \(f.h) \(end - slit) C \(f.h - 0.4) \(end - slit * 0.5) \(f.h - 2) \(end - slit * 0.3) \(f.h - 3) \(end)" }
            if kind == "slanted", family == .upper { left = "\(waisted) C \(f.w + 0.3) \(f.wy + (end - f.wy) * 0.3) \(f.h) \(end - 16) \(f.h) \(end - 8)" }
            let h = kind == "peplum" ? f.w + 10 : kind == "split" ? f.h - 3 : f.h, foot = close == "" ? "" : close == "wave" ? Self.wave(h, max(end, f.wy + 14)) : hem(h, close == "slanted" ? end + 7 : end, close)
            let other = left.map { "\(tops.left ?? tops.right) \($0) \(kind == "sideknot" ? hem(f.h, end, kind, left: true) : "L 0 \(end)")" } ?? tops.left.map { "\($0) \(down) \(foot)" }
            out = both("\(tops.right) \(down) \(kind == "slanted" && family == .upper ? "L 0 \(end)" : foot)", left: other)
        }
        cloth(out, .body)
        if let arm, raglan { sleeves(arm, f) }
        if d.has(.elbows), !d.hasSleeves { }
        front(f, out, bib: bib)
        if family == .dress, one { Skirt.lines(&self, Skirt(d, waist: f.w, at: f.wy), clip: out, part: .body) }
        if family == .overall, one { legLines(Legs(d, waist: f.w, at: f.wy, onto: true), clip: out, part: .body) }
    }
    /// A soft wave from (h, y) to the middle.
    static func wave(_ h: CGFloat, _ y: CGFloat) -> String { "C \(h * 0.72) \(y + 4) \(h * 0.5) \(y + 0.4) \(h * 0.34) \(y + 2.4) C \(h * 0.2) \(y + 4) \(h * 0.1) \(y + 3) 0 \(y + 2.4)" }
    private func bibTop() -> (right: String, left: String?) { ("M 0 15 L 11.4 15 C 12 22 13 27 17 33", nil) }

    /// Everything on top of the body, from the seams to the collar.
    private mutating func front(_ f: Frame, _ body: CGPath, bib: Bool) {
        let end = d.family == .upper ? f.l : body.boundingBox.maxY, main = ink(), closing = d[.closing], kind = d[.hem], h = f.h, ny = d.neckDepth, lace = d.has(.lace)
        let foot = d.family == .upper ? (kind == "curved" ? end + 6 : kind == "highlow" ? end - 12 : kind == "tied" ? end - 7 : end + 1) : d[.waist] == "none" ? (d.family == .overall ? f.wy + 27 : end) : f.wy
        // Open in front: the lining shows between two edges.
        if closing == "open" {
            let x: CGFloat = d.family == .upper ? 6.4 : 4, n = f.nw - 1
            let gap = both("M 0 -4 L \(n) -1 C \(n) 14 \(x) 22 \(x) 40 L \(x + (end > 80 ? 2.4 : 0.6)) \(foot + 12) L 0 \(foot + 12)"); fill(gap, d.paint(.lining).color, .lining, clip: body); line(gap, main, .body, clip: body)
            // The hem of the back ends a little higher.
            line(curve("M \(-x - 3) \(foot - 2) L \(x + 3) \(foot - 2)"), ink(.lining), .lining, alpha: 0.6, clip: gap)
        }
        let gap: CGFloat = d.family == .upper ? 6.4 : 4, solid = closing == "open" ? body.subtracting(both("M 0 0 L \(gap) 0 L \(gap) 34 L \(gap + (end > 80 ? 2.4 : 0.6)) \(foot + 12) L 0 \(foot + 12)")) : body
        // Hems.
        if d.family == .upper {
            switch kind {
            case "ribbed": let b = curve("M \(-h - 3) \(end - 6) C \(-h * 0.5) \(end - 5) \(h * 0.5) \(end - 5) \(h + 3) \(end - 6) L \(h + 3) \(end + 4) L \(-h - 3) \(end + 4) Z"); overlay(b, .hem, clip: solid); line(curve("M \(-h - 1) \(end - 6) C \(-h * 0.5) \(end - 5) \(h * 0.5) \(end - 5) \(h + 1) \(end - 6)"), ink(.hem), .hem, clip: solid); let m = CGMutablePath(); for x in stride(from: -h + 2, to: h, by: 2.7) { m.addPath(curve("M \(x) \(end - 4.2) L \(x) \(end - 0.4)")) }; line(m, ink(.hem), .hem, alpha: 0.5, clip: solid)
            case "gathered": let b = curve("M \(-h - 3) \(end - 5) L \(h + 3) \(end - 5) L \(h + 3) \(end + 4) L \(-h - 3) \(end + 4) Z"); overlay(b, .hem, clip: body); line(curve("M \(-h - 3) \(end - 5) C \(-h * 0.5) \(end - 4.2) \(h * 0.5) \(end - 4.2) \(h + 3) \(end - 5)"), ink(.hem), .hem, clip: body)
            case "elastic": let m = CGMutablePath(); for x in stride(from: -h + 1.6, to: h, by: 2.5) { m.addPath(curve("M \(x) \(end - 0.4) L \(x * 1.01) \(end - (Int(abs(x) * 10) % 3 == 0 ? 7.6 : 5.6))")) }; line(m, main, .body, alpha: 0.6, clip: body); line(curve("M \(-h - 3) \(end - 3) C \(-h * 0.5) \(end - 2.2) \(h * 0.5) \(end - 2.2) \(h + 3) \(end - 3)"), main, .body, clip: body)
            case "raw": fringe(curve("M \(-h + 0.4) \(end) C \(-h * 0.5) \(end + 0.9) \(h * 0.5) \(end + 0.9) \(h - 0.4) \(end)"), length: 2.2, part: .body, step: 1.1)
            case "tied", "sideknot":
                // Folds run to the knot, and two ends hang from it.
                let k = kind == "tied" ? CGPoint(x: 0, y: end - 5) : CGPoint(x: h * 0.8, y: end - 7.6), m = CGMutablePath()
                for (x, y) in kind == "tied" ? [(-15, -7), (-9, -13), (9, -13), (15, -7)] : [(-20, -1), (-15, -9), (-8, -15)] as [(CGFloat, CGFloat)] { m.addPath(curve("M \(k.x + x * 0.22) \(k.y + y * 0.22) C \(k.x + x * 0.5) \(k.y + y * 0.36) \(k.x + x * 0.8) \(k.y + y * 0.7) \(k.x + x) \(k.y + y)")) }
                line(m, main, .body, alpha: 0.6, clip: body)
                for (a, b) in [(-4.4, 9.6), (3.6, 11)] as [(CGFloat, CGFloat)] { cloth(curve("M \(k.x - 1.2) \(k.y) L \(k.x + a - 1.8) \(k.y + b) L \(k.x + a + 2.2) \(k.y + b - 1.6) L \(k.x + 1.4) \(k.y) Z"), .body, folds: false) }
                cloth(CGPath(ellipseIn: CGRect(x: k.x - 2.8, y: k.y - 2.4, width: 5.6, height: 4.8), transform: nil), .body, folds: false)
            case "ruffled": let y = end; let r = both("M 0 \(y - 3) L \(h + 0.4) \(y - 4) C \(h + 2) \(y) \(h + 3.4) \(y + 4) \(h + 4) \(y + 7) \(Self.frill(h + 4, y + 7))"); cloth(r, .hem, folds: false); folds(h, y - 2, y + 6, .hem)
            case "split": line(curve("M \(-h) \(end - 2) L \(h) \(end - 2)"), main, .body, alpha: 0.5, clip: body)
            case "legs": line(curve("M 4.6 76 C 7.6 67 14 62 \(h) 59.6 M -4.6 76 C -7.6 67 -14 62 \(-h) 59.6"), main, .body, alpha: 0.5, clip: body)
            case "curved": line(curve("M \(-h) \(end - 2.6) C \(-h + 5) \(end + 2.6) \(-h + 9) \(end + 3.8) \(-h + 13) \(end + 3.8) L \(h - 13) \(end + 3.8) C \(h - 9) \(end + 3.8) \(h - 5) \(end + 2.6) \(h) \(end - 2.6)"), main, .body, alpha: 0.45, clip: body)
            case "peplum": line(curve("M \(-f.w) \(f.wy) C -8 \(f.wy + 1.4) 8 \(f.wy + 1.4) \(f.w) \(f.wy)"), main, .body); folds(f.w + 8, f.wy + 3, end + 2, .body)
            case "straight": line(curve("M \(-h) \(end - 2.4) C \(-h * 0.5) \(end - 1.4) \(h * 0.5) \(end - 1.4) \(h) \(end - 2.4)"), main, .body, alpha: 0.5, clip: body)
            default: break
            }
            if lace, kind != "legs" { let y = kind == "highlow" ? end - 12 : end + 0.4; cloth(Self.scallops(from: CGPoint(x: -h, y: y), to: CGPoint(x: h, y: y), 4), .trim, folds: false) }
        }
        if d.has(.fringe) { fringe(curve("M \(-f.c + 3) 26 C -10 33 10 33 \(f.c - 3) 26"), length: 10, part: .body); if d.family == .upper, end > 60 { fringe(curve("M \(-h + 0.6) \(end - 0.4) C -8 \(end + 0.6) 8 \(end + 0.6) \(h - 0.6) \(end - 0.4)"), length: 7, part: .body) } }
        if d.has(.reflective) { for y in [32, 40] as [CGFloat] { line(curve("M \(-f.c - 2) \(y) L \(f.c + 2) \(y)"), Tint(hex: 0xD9DCDC), .trim, width: 2.6, clip: body) } }
        if d.has(.seams) {
            if d.isStrappy || d.family != .upper { for x in [7.6, 14.6] as [CGFloat] { seam("M \(x) 14 C \(x + 1) 24 \(x * 0.82) 34 \(x * 0.8) \(min(end, f.wy + (d.family == .upper ? 14 : 0))) M \(-x) 14 C \(-x - 1) 24 \(-x * 0.82) 34 \(-x * 0.8) \(min(end, f.wy + (d.family == .upper ? 14 : 0)))", alpha: 0.6, clip: body) } }
            else { seam("M \(-f.c - 2) 19 L \(f.c + 2) 19 M 14.4 26 L 10.6 \(end - 4) M -14.4 26 L -10.6 \(end - 4)", clip: body) }
        }
        if d.has(.stitches), !bib { let t = d.paint.color.mixed(with: .named("orange"), 0.7); line(curve("M \(f.s - 2) 6 C \(f.s - 3) 11 \(f.c - 5) 17 \(f.c - 2) \(f.ay + 1) M \(-f.s + 2) 6 C \(-f.s + 3) 11 \(-f.c + 5) 17 \(-f.c + 2) \(f.ay + 1) M \(-h) \(end - 3.4) L \(h) \(end - 3.4)"), t, .body, clip: body) }
        if d.has(.tucks) { let m = CGMutablePath(); for x in [4.4, 6.6, 8.8, 11] as [CGFloat] { m.addPath(curve("M \(x) \(max(ny, 9)) L \(x) 34 M \(-x) \(max(ny, 9)) L \(-x) 34")) }; line(m, main, .body, alpha: 0.6, clip: body) }
        if d.has(.smocking) { let m = CGMutablePath(); for y in stride(from: 24, to: 38, by: 3.4) as StrideTo<CGFloat> { m.move(to: CGPoint(x: -26, y: y)); for i in 0..<18 { m.addQuadCurve(to: CGPoint(x: -26 + CGFloat(i + 1) * 3, y: y), control: CGPoint(x: -24.5 + CGFloat(i) * 3, y: y + 2.6)) } }; line(m, main, .body, alpha: 0.65, clip: body) }
        if d.has(.embroidery) { embroidery(f, body, end, ny) }
        pockets(f, body, bib: bib, end: end)
        // On top of a pocket, where people sew and print too.
        print(on: body)
        shut(f, body, from: ny, to: foot, bib: bib)
        belt(f, body)
        if d.has(.stormflap) { let p = curve("M 3 9 L \(f.s - 1) 6 L \(f.c - 2) 22 C 16 27 8 27 2 25 Z"); cloth(p, .body, folds: false); line(curve("M \(-f.s + 1) 7 L \(-f.c + 2) 21 C -16 25 -9 25 -5 23"), main, .body, clip: body) }
        if d.has(.ruffles) { for side in [1, -1] as [CGFloat] { let x: CGFloat = 4 * side, m = CGMutablePath(); let top = max(ny - 2, 7), low = min(foot - 6, 46); m.move(to: CGPoint(x: x * 0.6, y: top)); var y = top, n = 0; while y < low { m.addQuadCurve(to: CGPoint(x: x + (n % 2 == 0 ? 2.6 : 3.4) * side, y: y + 4.4), control: CGPoint(x: x + 8.4 * side, y: y + 1)); y += 4.4; n += 1 }; m.addLine(to: CGPoint(x: x * 0.6, y: y)); m.closeSubpath(); cloth(m, .trim, folds: false, paint: d.paints["trim"] ?? d.paint) } }
        collar(f, body)
        hood(f)
        if bib { for x in [1, -1] as [CGFloat] { cord(curve("M \(x * 9.4) 18 C \(x * 9) 10 \(x * 8) 4 \(x * 6.6) -1"), .body, width: 3); let b = box(x * 9.4 - 2, 15.6, 4, 4.4, 1); fill(b, d.paint(.metal).color, .metal); line(b, ink(.metal), .metal) }; line(curve("M -12 18 L 12 18"), main, .body, alpha: 0.6, clip: body) }
        if d.has(.epaulettes) { for m in [1, -1] as [CGFloat] { let p = curve("M \(m * (f.nw + 2.4)) 1 L \(m * (f.s + 0.6)) \(f.sy) L \(m * (f.s - 0.6)) \(f.sy + 3.4) L \(m * (f.nw + 2)) 4.4 Z"); cloth(p, .body, folds: false); fill(dot(m * (f.nw + 4.2), 3.2, 0.8), d.paint(.closing).color, .closing) } }
        if d.has(.studs) { let m = CGMutablePath(); for i in 0..<6 { let t = CGFloat(i) / 5, x = f.nw + 3 + (f.s - f.nw - 4) * t, y = 3.2 + 3 * t; m.addPath(dot(x, y, 0.75)); m.addPath(dot(-x, y, 0.75)); m.addPath(dot(x, y + 3, 0.75)); m.addPath(dot(-x, y + 3, 0.75)) }; fill(m, d.paint(.metal).color, .metal); line(m, ink(.metal), .metal, alpha: 0.7) }
        if d.has(.badge) { let p = curve("M -13.6 19 L -7.6 19 L -7.6 23.6 C -7.6 26 -9.4 27.2 -10.6 27.8 C -11.8 27.2 -13.6 26 -13.6 23.6 Z"); fill(p, d.paint(.trim).color, .trim); line(p, ink(.trim), .trim) }
        if d.has(.bow) { bow(CGPoint(x: 0, y: max(ny + 1, d.isStrappy ? 17 : 8)), 5.4, .trim, tails: false) }
        if d.has(.piping) { piping(f, body, end) }
    }
    /// A part that lies on another one and follows its outline.
    mutating func overlay(_ p: CGPath, _ part: Part, clip: CGPath) {
        guard d.paints[part.rawValue] != nil else { return }
        let from = layers.count; cloth(p, part, folds: false, edge: false)
        for i in from..<layers.count { if let c = layers[i].clip { layers[i].clip = c.intersection(clip) } else { layers[i].clip = clip } }
    }
    /// A hem drawn together: small bulges between the threads.
    static func puckers(_ h: CGFloat, _ y: CGFloat) -> String { let n = max(Int(h / 2.5), 2), s = h / CGFloat(n); return (0..<n).map { i in let x = h - s * CGFloat(i); return "Q \(x - s * 0.5) \(y + 1.5) \(x - s) \(y)" }.joined(separator: " ") }
    static func frill(_ h: CGFloat, _ y: CGFloat) -> String { let n = max(Int(h / 5), 2), s = h / CGFloat(n); return (0..<n).map { i in let x = h - s * CGFloat(i); return "Q \(x - s * 0.5) \(y + 4) \(x - s) \(y)" }.joined(separator: " ") }
    /// Folds that start at the waist and open towards the hem.
    private mutating func folds(_ h: CGFloat, _ from: CGFloat, _ to: CGFloat, _ part: Part) { let m = CGMutablePath(); for t in [-0.75, -0.4, 0.1, 0.45, 0.8] as [CGFloat] { m.addPath(curve("M \(h * t * 0.86) \(from) L \(h * t) \(to)")) }; line(m, ink(part), part, alpha: 0.5) }

    private mutating func piping(_ f: Frame, _ body: CGPath, _ end: CGFloat) {
        let t = d.paint(.trim).color
        if d[.closing] == "open" { let x: CGFloat = 6.4; for m in [1, -1] as [CGFloat] { line(curve("M \(m * (f.nw - 1)) -1 C \(m * (f.nw - 1)) 14 \(m * x) 22 \(m * x) 40 L \(m * (x + (end > 80 ? 2.4 : 0.6))) \(end + 6)"), t, .trim, width: 1.8, clip: body) } }
        else if d[.collar] == "none" || d.hasBand, !["thin", "strapless", "halter", "off", "one"].contains(d[.shoulders]) { let e = edge(neckline(f).cut); line(e, t, .trim, width: 1.8, clip: body) }
        // Along the arms and the hem.
        if d.isStrappy || !d.hasSleeves { line(body, t, .trim, width: 2, clip: CGPath(rect: CGRect(x: -60, y: 2.6, width: 120, height: f.ay - 1), transform: nil).intersection(body)) }
        if d.family == .upper { line(curve("M \(-f.h - 3) \(end - 0.4) C \(-f.h * 0.5) \(end + 0.6) \(f.h * 0.5) \(end + 0.6) \(f.h + 3) \(end - 0.4)"), t, .trim, width: 2, clip: body) }
        if let a = arm(f) { let n = CGPoint(x: a.dir.x * 1.2, y: a.dir.y * 1.2), p = curve("M \(a.out.x - n.x) \(a.out.y - n.y) L \(a.inn.x - n.x) \(a.inn.y - n.y)"); line(d[.shoulders] == "one" ? p : p + p.flipped, t, .trim, width: 1.5) }
    }
    private func edge(_ cut: String) -> CGPath { curve(cut) + curve(cut).flipped }

    private mutating func embroidery(_ f: Frame, _ body: CGPath, _ end: CGFloat, _ ny: CGFloat) {
        let t = d.paint(.trim).color, m = CGMutablePath(), l = CGMutablePath(), low = max(ny + 15, 24)
        let u = both("M 0 \(low) L 3 \(low) L 3 \(max(ny, 7)) C \(f.nw + 1) \(ny * 0.7 + 1) \(f.nw + 2.6) 4 \(f.nw + 2.6) 1"); line(u, t, .trim, width: 1.1, clip: body)
        for y in stride(from: max(ny, 8) + 1.4, to: low, by: 3) { m.addPath(curve("M 0 -1 L 1 0 L 0 1 L -1 0 Z").moved(5.4, y)); m.addPath(curve("M 0 -1 L 1 0 L 0 1 L -1 0 Z").moved(-5.4, y)) }
        let hem = CGMutablePath(); if d.family == .upper { hem.addPath(curve("M \(-f.h - 2) \(end - 6) L \(f.h + 2) \(end - 6) M \(-f.h - 2) \(end - 1.4) L \(f.h + 2) \(end - 1.4)")); for x in stride(from: -f.h, to: f.h, by: 3.4) { m.addPath(curve("M 0 -1.3 L 1.1 0 L 0 1.3 L -1.1 0 Z").moved(x + 1.7, end - 3.7)) } }
        if let a = arm(f), d[.arm] != "kimono" { for k in [2.4, 5.4] as [CGFloat] { l.addPath(curve("M \(a.out.x - a.dir.x * k) \(a.out.y - a.dir.y * k) L \(a.inn.x - a.dir.x * k) \(a.inn.y - a.dir.y * k)")); l.addPath(curve("M \(a.out.x - a.dir.x * k) \(a.out.y - a.dir.y * k) L \(a.inn.x - a.dir.x * k) \(a.inn.y - a.dir.y * k)").flipped) } }
        if d.family == .upper { line(hem, t, .trim, width: 0.9, clip: body) }; line(l, t, .trim, width: 0.9); fill(m, t, .trim, clip: body)
    }

    /// The edge of a pocket that is only a slit.
    var welt: Tint { d.paints["pockets"]?.color ?? ink() }
    private mutating func pockets(_ f: Frame, _ body: CGPath, bib: Bool, end: CGFloat) {
        func pocket(_ p: CGPath) { let c = layers.count; cloth(p, .pockets, folds: false); if d.paints["pockets"] == nil, d.paint.weave == .plain { layers.insert(Layer(path: p, tint: ink(), alpha: 0.12, part: .pockets), at: c + 1) } }
        func square(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath { curve("M \(x - w / 2) \(y) L \(x + w / 2) \(y) L \(x + w / 2) \(y + h * 0.82) L \(x) \(y + h) L \(x - w / 2) \(y + h * 0.82) Z") }
        if bib { if d.has(.chest) || d.has(.chest2) { pocket(square(0, 21, 12, 12)) } }
        else {
            for x in d.has(.chest2) ? [-12, 12] : d.has(.chest) ? [12] : [] as [CGFloat] { pocket(square(x, 20, 9.4, 11)); if d.has(.chest2) { let q = curve("M \(x - 5.2) 19.4 L \(x + 5.2) 19.4 L \(x + 5.2) 22.6 L \(x) 25 L \(x - 5.2) 22.6 Z"); cloth(q, .pockets, folds: false); fill(dot(x, 23, 0.8), d.paint(.closing).color, .closing) } }
        }
        let y = d.family == .upper ? min(max(end * 0.56, 34), 66) : f.wy + 8, low = d.family == .upper && end < 60 ? end - 21 : y, inner = d.family == .upper ? body : body
        if d.has(.kangaroo) { let y = min(end, 80) - 25; pocket(curve("M -11.6 \(y) L 11.6 \(y) L 16.4 \(y + 11.6) L 16.4 \(y + 18) L -16.4 \(y + 18) L -16.4 \(y + 11.6) Z")) }
        guard d.family == .upper else { if d.has(.slant) { line(curve("M \(f.w - 4) \(f.wy + 3) C \(f.w - 3) \(f.wy + 10) \(f.w + 1) \(f.wy + 14) \(f.w + 5) \(f.wy + 15) M \(-f.w + 4) \(f.wy + 3) C \(-f.w + 3) \(f.wy + 10) \(-f.w - 1) \(f.wy + 14) \(-f.w - 5) \(f.wy + 15)"), ink(.below), .pockets) }; if d.has(.patch) || d.has(.flap) { for x in [-f.w * 0.62 - 3, f.w * 0.62 + 3] { let p = square(x, f.wy + 10, 12, 14); pocket(p) } }; return }
        if d.has(.patch) { for x in [-14, 14] as [CGFloat] { pocket(square(x, low, 13, 14.4)) } }
        if d.has(.flap) { for x in [-14.4, 14.4] as [CGFloat] { let p = box(x - 6.8, low, 13.6, 5.4, 1.2); cloth(p, .pockets, folds: false) } }
        if d.has(.slant) { line(curve("M 12.4 \(low - 1) L 17.6 \(low + 12) M -12.4 \(low - 1) L -17.6 \(low + 12)"), welt, .pockets, width: 1.6, clip: inner) }
        if d.has(.zipped) { let p = curve("M 11 \(low - 2) L 17 \(low + 10) M -11 \(low - 2) L -17 \(low + 10)"); line(p, welt, .pockets, width: 2.2); line(p, d.paint(.metal).color, .pockets, width: 0.9) }
    }

    /// How it closes.
    private mutating func shut(_ f: Frame, _ body: CGPath, from ny: CGFloat, to foot: CGFloat, bib: Bool) {
        let t = d.paint(.closing).color, rim = Pen.ink(for: t), main = ink(), top = d[.collar] == "funnel" ? -8 : d[.collar] == "stand" || d[.neck] == "high" ? -3.4 : ny
        func button(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat = 1.1) { if d.has(.snaps) { let m = d.paints["closing"] != nil ? t : Tint(hex: 0xEFE3C8); fill(dot(x, y, r * 1.15), m, .closing); line(dot(x, y, r * 1.15), Pen.ink(for: m), .closing); return }; fill(dot(x, y, r), t, .closing); fill(dot(x, y, r * 0.4), rim, .closing, alpha: 0.7) }
        func column(_ x: CGFloat, _ a: CGFloat, _ b: CGFloat, _ step: CGFloat, r: CGFloat = 1.1) { let n = max(Int(((b - a) / step).rounded()), 1); for i in 0...n { button(x, a + (b - a) * CGFloat(i) / CGFloat(n), r) } }
        func zip(_ p: CGPath, _ x: CGFloat, _ y: CGFloat) { let pale = d.paints["closing"] != nil ? t : d.paint.color.mixed(with: Tint(hex: 0xEFE3C8), 0.6); line(p, main, .closing, width: 1.9); line(p, pale, .closing, width: 0.7); fill(box(x - 0.9, y + 1, 1.8, 4, 0.9), Pen.ink(for: pale), .closing) }
        let large = (Form.named(d.form)?.kind.group == .layers), isLong = foot > 74
        switch d[.closing] {
        case "buttons":
            let w: CGFloat = d.hasLapels ? 0 : 1.9
            if d.hasLapels { line(curve("M 0 \(ny) C 0.4 \(ny + 12) 1 \(foot - 9) \(d.form == "suit" || d.form == "blazer" ? 5 : 0.6) \(foot + 3)"), main, .body, clip: body); column(0, ny + 3, min(ny + (isLong && foot > 90 ? 38 : 13), max(foot - 4, ny + 4)), 13, r: 1.4) }
            else { line(curve("M \(-w) \(ny) L \(-w) \(foot + 8) M \(w) \(ny) L \(w) \(foot + 8)"), main, .closing, alpha: 0.6, clip: body); column(0, max(ny + 5, 13), foot - 6, large ? 11 : 9.4, r: large ? 1.3 : 1) }
        case "snaps": line(curve("M 3 \(ny) L 3 \(foot + 8)"), main, .closing, clip: body); let n = max(Int((foot - ny - 10) / 12), 2); for i in 0...n { let y = max(ny + 4, 12) + (foot - 8 - max(ny + 4, 12)) * CGFloat(i) / CGFloat(n), m = d.paints["closing"] != nil ? t : Tint(hex: 0xEFE3C8); fill(dot(0, y, 1.25), m, .closing); line(dot(0, y, 1.25), Pen.ink(for: m), .closing) }
        case "half": let low = min(max(ny + 14, 22), foot - 6), p = curve("M -2.1 \(max(ny - 2, 0)) L 2.1 \(max(ny - 2, 0)) L 2.1 \(low) L -2.1 \(low) Z"); fill(p, main, .closing, alpha: 0.12, clip: body); line(p, main, .closing, alpha: 0.8, clip: body); column(0, ny + 3.4, low - 3, 5)
        case "zip": zip(curve("M 0 \(top) L 0 \(foot)"), 0, max(top, 0))
        case "halfzip": let low = min(max(ny + 18, 25), foot - 4); zip(curve("M 0 \(top) L 0 \(low)"), 0, low - 6)
        case "slantzip": zip(curve("M \(d.hasLapels ? 0 : 7) \(d.hasLapels ? ny : max(ny - 2, 3)) L -7 \(foot)"), -4, foot - 14)
        case "double": line(curve("M 7.4 \(d.hasLapels ? ny - 6 : ny) L 7.4 \(foot + 8)"), main, .body, clip: body); let a = d.hasLapels ? ny + 6 : max(ny + 7, 15), b = min(a + (isLong ? 26 : 22), foot - 6); for x in [-6, 5] as [CGFloat] { column(x, a, b, 12.4, r: 1.5) }
        case "toggles": line(curve("M 4 \(ny) L 4 \(foot + 6)"), main, .body, clip: body); for y in stride(from: max(ny + 10, 24), to: min(foot - 10, 66), by: 15) { let rope = Tint(hex: 0xEFE3C8), m = d.paints["closing"] != nil ? t : Tint(hex: 0x6B4630); line(curve("M -7 \(y) L 7 \(y)"), rope, .closing, width: 1); let p = box(-2.6, y - 1.2, 5.2, 2.4, 1.2); fill(p, m, .closing); line(p, Pen.ink(for: m), .closing) }
        case "knots": line(curve("M 0 \(ny) L 0 \(foot + 6)"), main, .body, clip: body); for y in stride(from: max(ny + 4, 12), to: foot - 6, by: 10) { line(curve("M -7 \(y) L 7 \(y)"), t, .closing, width: 1.3); fill(dot(0, y, 1.5) + dot(-7, y, 1.2) + dot(7, y, 1.2), t, .closing); line(dot(0, y, 1.5), rim, .closing, alpha: 0.6) }
        case "side":
            let p = curve("M 0 \(ny) C 6 \(ny + 6) \(f.s - 5) \(ny + 7) \(f.c - 4) \(f.ay)"); line(p, main, .closing, width: 1.3, clip: body); if d.has(.piping) { line(p, d.paint(.trim).color, .trim, width: 1.4, clip: body) }
            let k = d.paints["closing"] != nil ? t : d.has(.piping) ? d.paint(.trim).color : t; for (x, y) in [(1.4, ny + 2), (9, ny + 7.4), (f.c - 5.4, f.ay - 2)] { fill(dot(x, y, 1.3), k, .closing); line(curve("M \(x - 2.6) \(y - 0.6) L \(x + 2.6) \(y + 0.6)"), k, .closing, width: 1) }
        case "lacing": let low = min(foot - 3, 46), a = max(ny + 2, 17); line(curve("M -3.4 \(a - 1) L -2.8 \(low) M 3.4 \(a - 1) L 2.8 \(low)"), main, .body, clip: body); let m = CGMutablePath(); var y = a + 1; while y + 4 <= low { m.addPath(curve("M -3 \(y) L 3 \(y + 4) M 3 \(y) L -3 \(y + 4)")); y += 4 }; cord(m, .closing, width: 0.8); bow(CGPoint(x: 0, y: a), 3.4, .closing, tails: true)
        case "tie" where d[.belt] == "tie": break
        case "tie": if d.neckWraps { bow(CGPoint(x: d[.length] == "crop" ? 5 : f.w - 5, y: min(f.wy, foot - 4)), 5, .closing, tails: true, paint: d.paints["closing"] ?? d.paint) } else { bow(CGPoint(x: 0, y: ny + 2), 4.6, .closing, tails: true, paint: d.paints["closing"] ?? d.paint) }
        default: if d.hasShirtCollar || d[.collar] == "camp", d[.closing] == "none" { line(curve("M 0 \(ny) L 0 \(ny + 6)"), main, .body, clip: body) }
        }
        if d.neckWraps, d[.closing] != "open" {
            // One side over the other, down to the waist or the hem.
            let x = f.w + 1, low = d.family == .dress ? (d[.waist] == "none" ? body.boundingBox.maxY - 1 : f.wy) : d[.length] == "crop" ? f.l : max(foot, f.wy), y = d.family == .dress && d[.waist] == "none" || foot > 80 ? 48 : low - 4
            line(curve(d.hasLapels ? "M 0 \(ny) C 3 \(ny + 8) \(x - 11) 38 \(x - 11) 47" : "M \(-f.nw) 0 C \(-f.nw + 1.4) 9 -3 18 2 26 C 7 34 \(x - 6) \(y - 4) \(x + 3) \(y)"), main, .body, width: 1.1, clip: body)
            if y == 48 { line(curve("M \(x - 11) 47 L \(x - 9) \(low + 3)"), main, .body, clip: body) }
            if d.form == "kimono" || d.form == "robe" || d.form == "hanbok" { let c = d.paint(.collar), t = d.paints["collar"]?.color ?? c.color.mixed(with: Tint(hex: 0xF8F5EE), 0.5); let p = curve("M \(f.nw) -1 C \(f.nw - 1) 9 4 19 -1 27 C -5 34 -9 40 -13 \(min(y - 2, 46)) "), q = curve("M \(-f.nw) -1 C \(-f.nw + 1) 9 -4 19 1 27 C 5 34 9 40 13 \(min(y - 2, 46))"); for k in [p, q] { line(k, Pen.ink(for: t), .collar, width: 5.4, clip: body); line(k, t, .collar, width: 4, clip: body) } }
        }
    }

    mutating func bow(_ c: CGPoint, _ r: CGFloat, _ part: Part, tails: Bool, paint: Paint? = nil) {
        let x = c.x, y = c.y
        if tails { for (dx, k) in [(-1, 1.0), (1, 1.15)] as [(CGFloat, CGFloat)] { cloth(curve("M \(x) \(y) L \(x + dx * r * 0.5) \(y + r * 2.3 * k) L \(x + dx * r * 0.95) \(y + r * 2.15 * k) L \(x + dx * r * 0.4) \(y) Z"), part, folds: false, paint: paint) } }
        for m in [1, -1] as [CGFloat] { cloth(curve("M \(x) \(y) C \(x + m * r * 0.5) \(y - r * 0.9) \(x + m * r * 1.4) \(y - r * 0.8) \(x + m * r * 1.4) \(y - r * 0.1) C \(x + m * r * 1.4) \(y + r * 0.6) \(x + m * r * 0.5) \(y + r * 0.6) \(x) \(y) Z"), part, folds: false, paint: paint) }
        cloth(dot(x, y, r * 0.3), part, folds: false, paint: paint)
    }

    private mutating func belt(_ f: Frame, _ body: CGPath) {
        guard d[.belt] != "none", d[.belt] != "" else { return }
        let y = d.family == .upper ? min(d.form == "robe" || f.l > 80 ? 46 : f.wy + 2, f.l - 8) : f.wy + 0.6, b = body.boundingBox, wide = d.family == .upper || d[.waist] == "none" ? body : CGPath(rect: CGRect(x: -f.w - 0.4, y: y - 9, width: f.w * 2 + 0.8, height: 18), transform: nil)
        func band(_ h: CGFloat) -> CGPath { curve("M \(b.minX - 2) \(y - h / 2) C -8 \(y - h / 2 + 1.2) 8 \(y - h / 2 + 1.2) \(b.maxX + 2) \(y - h / 2) L \(b.maxX + 2) \(y + h / 2) C 8 \(y + h / 2 + 1.2) -8 \(y + h / 2 + 1.2) \(b.minX - 2) \(y + h / 2) Z").intersection(wide) }
        switch d[.belt] {
        case "tie": cloth(band(4.2), .belt, folds: false); bow(CGPoint(x: -3, y: y + 1), 4, .belt, tails: true)
        case "leather": cloth(band(4), .belt, folds: false); let q = box(-3.2, y - 2.6, 6.4, 6.6, 1.2); line(q, ink(.metal), .metal, width: 2.2); line(q, d.paint(.metal).color, .metal, width: 1.2)
        case "rope": cord(curve("M \(-min(f.w + 1, b.maxX)) \(y) C -8 \(y + 1.4) 8 \(y + 1.4) \(min(f.w + 1, b.maxX)) \(y)"), .belt, width: 1.8); cord(curve("M -4 \(y + 1) C -7 \(y + 8) -5 \(y + 12) -7 \(y + 18) M -3 \(y + 1) C -2 \(y + 8) -4 \(y + 12) -2.4 \(y + 16)"), .belt, width: 1.4)
        case "sash": cloth(band(12), .belt, folds: false); line(curve("M \(b.minX) \(y - 0.4) C -8 \(y + 0.8) 8 \(y + 0.8) \(b.maxX) \(y - 0.4)"), d.paint(.belt).color.mixed(with: .named("cream"), 0.6), .belt, width: 1.6, clip: band(12))
        case "chain": let m = CGMutablePath(); for x in stride(from: -f.w + 1, through: f.w - 1, by: 2.6) { m.addPath(dot(x, y + 1.2 - abs(x) * 0.05, 1.3)) }; line(m, ink(.belt), .belt, width: 1.3); line(m, d.paint(.belt).color, .belt, width: 0.7)
        default: let m = CGMutablePath(); for x in stride(from: -f.w - 3, to: f.w + 4, by: 2.4) { m.addPath(curve("M \(x) \(y - 4.4) L \(x + 0.2) \(y + 4.6)")) }; line(m, ink(), .belt, alpha: 0.6, clip: wide); line(curve("M \(b.minX) \(y - 1) C -8 \(y) 8 \(y) \(b.maxX) \(y - 1) M \(b.minX) \(y + 1.4) C -8 \(y + 2.4) 8 \(y + 2.4) \(b.maxX) \(y + 1.4)"), ink(), .belt, clip: wide)
        }
    }

    // MARK: Collars and hoods

    private mutating func collar(_ f: Frame, _ body: CGPath) {
        let w = f.nw, y = d.neckDepth
        func pair(_ p: CGPath) { cloth(p, .collar, folds: false); cloth(p.flipped, .collar, folds: false) }
        func behind() { fill(curve("M \(-w + 1) -2.6 C -3 -0.6 3 -0.6 \(w - 1) -2.6 C \(w - 2) 1.6 4 5.4 0 7.4 C -4 5.4 \(-w + 2) 1.6 \(-w + 1) -2.6 Z"), d.paint(.lining).color, .lining); line(curve("M \(-w + 1) -2.6 C -3 -0.6 3 -0.6 \(w - 1) -2.6"), ink(.collar), .collar) }
        if ["thin", "strapless", "off", "one", "halter"].contains(d[.shoulders]) { return }
        if d[.neck] == "high" || d[.neck] == "mock", !d.hasLapels, !d.hasShirtCollar, !["polo", "stand", "funnel", "camp"].contains(d[.collar]) {
            let h: CGFloat = d[.neck] == "high" ? 8.8 : 4.4; cloth(curve("M \(-w) 0.6 C \(-w + 1) -3 \(-w + 1.4) \(-h * 0.6) \(-w + 1.2) \(-h) C -3 \(-h - 1.4) 3 \(-h - 1.4) \(w - 1.2) \(-h) C \(w - 1.4) \(-h * 0.6) \(w - 1) -3 \(w) 0.6 C 4 3.4 -4 3.4 \(-w) 0.6 Z"), .collar, folds: false); if h > 5 { line(curve("M \(-w + 1.3) -4.6 C -3 -3 3 -3 \(w - 1.3) -4.6"), ink(.collar), .collar, alpha: 0.6) }
        }
        if d[.neck] == "keyhole", ["none", "frill"].contains(d[.collar]) || d.hasBand { let p = curve("M 0 7.4 C 1 10 2.2 13 1.6 16 C 1.2 18 -1.2 18 -1.6 16 C -2.2 13 -1 10 0 7.4 Z"); fill(p, d.paint(.lining).color, .lining); line(p, ink(), .body) }
        if d[.neck] == "cowl", d[.collar] == "none" || d.hasBand { fill(both("M 0 24.4 C 6 24.4 \(w) 17 \(w + 3) 9 L \(w + 2) 4 C 8 16 4 18.4 0 18.4 Z"), ink(), .body, alpha: 0.2, clip: body); fill(both("M 0 31 C 9 31 \(w + 2) 24 \(w + 5) 15 L \(w + 4) 12 C \(w + 1) 20 8 27.4 0 27.4 Z"), ink(), .body, alpha: 0.13, clip: body); line(curve("M \(-w - 1) 4 C -7 17 7 17 \(w + 1) 4 M \(-w - 2.4) 7 C -9 21 9 21 \(w + 2.4) 7 M \(-w - 3) 12 C -9 26 9 26 \(w + 3) 12"), ink(), .body, alpha: 0.6, clip: body) }
        switch d[.collar] {
        case "shirt": behind(); pair(curve("M 0 7.4 L 5.8 13.4 L \(w + 3.6) 3.6 C \(w + 2) 0 \(w + 0.4) -2 \(w - 1) -2.6 C \(w - 2) 1.6 4 5.4 0 7.4 Z"))
        case "buttondown": behind(); pair(curve("M 0 7.4 L 5 15 L \(w + 2.6) 4 C \(w + 2) 0 \(w + 0.4) -2 \(w - 1) -2.6 C \(w - 2) 1.6 4 5.4 0 7.4 Z")); for m in [1, -1] as [CGFloat] { fill(dot(m * 5.3, 12.8, 0.8), d.paint(.closing).color, .closing); line(dot(m * 5.3, 12.8, 0.8), ink(.collar), .closing, alpha: 0.7) }
        case "wing": behind(); pair(curve("M 0 7.4 L 11.6 19 L \(w + 6.4) 5 C \(w + 3) 0.6 \(w + 0.8) -2 \(w - 1) -2.6 C \(w - 2) 1.6 4 5.4 0 7.4 Z"))
        case "polo": behind(); pair(curve("M 0 7.4 L 5 12 L \(w + 3.2) 3.6 C \(w + 2) 0 \(w + 0.4) -2 \(w - 1) -2.6 C \(w - 2) 1.6 4 5.4 0 7.4 Z")); if d.has(.piping) { let e = curve("M 5 10.8 L \(w + 2.2) 3.2"); line(e + e.flipped, d.paint(.trim).color, .trim, width: 1) }
        case "camp": pair(curve("M 0 \(y + 0.6) L 6 5.6 L 11.6 11.4 L \(w + 4.6) 3.4 C \(w + 2) -0.4 \(w) -2 \(w - 1.4) -2.4 C \(w - 1.6) 2 \(w - 3) 5 0 \(y + 0.6) Z")); line(curve("M \(-w + 1.4) -2.4 C -3 -0.4 3 -0.4 \(w - 1.4) -2.4"), ink(.collar), .collar, width: 1.6)
        case "stand": let p = curve("M 0 6.4 L 0.6 1.8 C 4 0.6 \(w - 1.4) -1.4 \(w - 0.8) -3.8 L \(w + 1) 0.6 C \(w - 1) 3.4 4 5.8 0 6.4 Z"); fill(curve("M \(-w + 0.8) -3.8 C -3 -5 3 -5 \(w - 0.8) -3.8 C \(w - 1.4) -1.4 4 0.6 0 1.8 C -4 0.6 \(-w + 1.4) -1.4 \(-w + 0.8) -3.8 Z"), d.paint(.lining).color, .lining); line(curve("M \(-w + 0.8) -3.8 C -3 -5 3 -5 \(w - 0.8) -3.8"), ink(.collar), .collar); pair(p)
        case "funnel": cloth(curve("M \(-w - 1.4) 2.4 C \(-w - 0.6) -2 \(-w) -6 \(-w + 0.4) -9.4 C -3 -11 3 -11 \(w - 0.4) -9.4 C \(w) -6 \(w + 0.6) -2 \(w + 1.4) 2.4 C 5 6 -5 6 \(-w - 1.4) 2.4 Z"), .collar, folds: false); if d[.closing] == "zip" { let p = curve("M 0 -9.8 L 0 6"); line(p, ink(), .closing, width: 1.9); line(p, d.paint(.closing).color.mixed(with: Tint(hex: 0xEFE3C8), 0.6), .closing, width: 0.7) }
        case "round": behind(); pair(curve("M 0 7.4 C 0.6 13 6 16 10 13.4 C \(w + 6) 11 \(w + 5) 4.4 \(w + 1) 0.4 L \(w - 1) -2.4 C \(w - 2) 1.6 4 5.4 0 7.4 Z"))
        case "notch", "peak", "shawl":
            let tip: String = switch d[.collar] { case "notch": "L \(w + 6.2) 11.6 L \(w + 2.8) 14 L \(w + 6) 17.4"; case "peak": "L \(w + 4.2) 9.4 L \(w + 3) 13.6 L \(w + 9) 10.6"; default: "C \(w + 7.4) 8 \(w + 4.4) \(y * 0.62) 0 \(y)" }
            let p = d[.collar] == "shawl" ? curve("M \(w) -1.4 \(tip) L \(w - 2.6) 6 Z") : curve("M \(w) -1 \(tip) C \(w + 2) \(y * 0.66) 4 \(y * 0.84) 0 \(y) L \(w - 2.4) 6 Z")
            pair(p); line(curve("M \(w) -0.4 C 4 2.6 -4 2.6 \(-w) -0.4"), Pen.ink(for: d.paint(.collar).color), .collar, width: 3.4); line(curve("M \(w) -0.4 C 4 2.6 -4 2.6 \(-w) -0.4"), d.paint(.collar).color, .collar, width: 2)
        case "sailor": pair(curve("M 0 \(max(y, 15) + 1) L \(w + 7) 14 L \(w + 9) 4 C \(w + 4) 0.6 \(w + 1) -1 \(w - 0.6) -1.6 Z")); let e = curve("M 1.6 \(max(y, 15) - 0.8) L \(w + 5.6) 12.4 L \(w + 7) 4.4"); line(e + e.flipped, d.paint(.trim).color, .trim, width: 1.1); bow(CGPoint(x: 0, y: max(y, 15) + 2), 4, .trim, tails: true)
        case "bow": cloth(curve("M \(-w) 0 C -5 -3 5 -3 \(w) 0 C \(w - 0.6) 4 4 7.4 0 7.8 C -4 7.4 \(-w + 0.6) 4 \(-w) 0 Z"), .collar, folds: false); bow(CGPoint(x: 0, y: 8.6), 6, .collar, tails: true)
        case "fine", "rib", "thick":
            var k: CGFloat = d[.collar] == "fine" ? 0.56 : d[.collar] == "thick" ? 1.6 : 1
            guard d[.closing] != "open" else {
            // A band all the way down both edges.
            let t = d.paint(.collar).color, x: CGFloat = 6.4, end = f.l; for m in [1, -1] as [CGFloat] { let p = curve("M \(m * (w - 0.6)) -0.6 C \(m * (w - 1)) 14 \(m * x) 22 \(m * x) 40 L \(m * (x + (end > 80 ? 2.4 : 0.6))) \(end + 6)"); line(p, Pen.ink(for: t), .collar, width: 3.6 * k + 1.4, clip: body); line(p, t, .collar, width: 3.6 * k, clip: body) }; break }
            guard !["high", "mock"].contains(d[.neck]) else { break }
            // Where the neck is wide the band lies flat, or it would stand off the shoulders.
            let flat = ["boat", "wide"].contains(d.neck), low: CGFloat = flat ? 1.1 : 0; if flat { k *= 1.5 }
            let ring = flat ? body : edge(neckline(f).cut).copy(strokingWithWidth: 3.2 * k + 1.2, lineCap: .butt, lineJoin: .miter, miterLimit: 4), t = d.paint(.collar).color, e = edge(neckline(f).cut); line(e, Pen.ink(for: t), .collar, width: 3.2 * k + 1.4, clip: body.union(ring)); line(e, t, .collar, width: 3.2 * k, clip: body.union(ring))
            if d[.collar] == "thick" { let m = CGMutablePath(); for r in e.rings(2) { for (i, p) in r.enumerated() where i > 0 && i < r.count - 1 { let q = r[i - 1], n = r[i + 1], l = max(hypot(n.x - q.x, n.y - q.y), 0.1), u = CGPoint(x: -(n.y - q.y) / l * 2, y: (n.x - q.x) / l * 2); m.move(to: CGPoint(x: p.x - u.x, y: p.y - u.y)); m.addLine(to: CGPoint(x: p.x + u.x, y: p.y + u.y)) } }; line(m, Pen.ink(for: t), .collar, alpha: 0.5, clip: body.union(ring)) }
            let back = curve("M \(-neckline(f).nw) \(low) C \(-w * 0.6) 3 \(w * 0.6) 3 \(neckline(f).nw) \(low)"); if d.neck != "boat" { line(back, Pen.ink(for: t), .collar, width: flat ? 2 : 3); line(back, t.mixed(with: Self.shadow, 0.18), .collar, width: flat ? 0.9 : 1.8) }
        case "frill": let e = edge(neckline(f).cut).rings(3), m = CGMutablePath(); for r in e { for (i, p) in r.enumerated() where i > 0 { let q = r[i - 1], k: CGFloat = 1.5; m.move(to: q); m.addQuadCurve(to: p, control: CGPoint(x: (p.x + q.x) / 2 + (p.x > 0 ? 3 : -3) * k * 0.7, y: (p.y + q.y) / 2 + 3 * k)); m.closeSubpath() } }; cloth(m, .collar, folds: false)
        default: if !["high", "mock", "wrap", "cowl"].contains(d[.neck]), !d.isStrappy || d[.shoulders] == "wide", d[.waist] != "bib", d[.closing] != "open" { let c = neckline(f).cut; let e = edge(c); line(e, ink(), .body, width: 4.4, alpha: 0.16, clip: body) }
        }
    }
    private mutating func hood(_ f: Frame) {
        guard d[.hood] != "none", d[.hood] != "", !d.isStrappy else { return }
        let w = f.nw + 0.5, outer = both("M 0 -8 C \(w * 0.7) -8.4 \(w + 4.6) -4.4 \(w + 4.4) 1.8 C \(w + 3.6) 7 5 9.6 0 14"), hole = both("M 0 -4.2 C \(w * 0.5) -4.4 \(w) -2 \(w - 0.4) 1.4 C \(w - 1.4) 5 4 6.4 0 10")
        if d[.hood] == "fur" { cloth(outer, .hood, folds: false); let ring = both("M 0 -7 C \(w * 0.7) -7.4 \(w + 3.4) -4 \(w + 3) 1.6 C \(w + 2) 6.4 5 9 0 13"); let fur = d.paints["trim"] ?? Paint(Tint(hex: 0xC9AD80), .fur); var p = fur; p.fabric = .fur; cloth(ring, .trim, folds: false, paint: p) } else { cloth(outer, .hood, folds: false) }
        fill(hole, d.paint(.lining).color, .lining); line(hole, ink(.hood), .hood)
        if d[.closing] != "toggles", d[.closing] != "snaps" { let cord = d.paint(.hood).color.mixed(with: Tint(hex: 0xF8F5EE), 0.7); line(curve("M -3 11.4 C -3.6 16 -3.2 19 -3.8 22 M 3 11.4 C 3.6 16 3 20 3.6 24"), Pen.ink(for: cord), .hood, width: 1.7); line(curve("M -3 11.4 C -3.6 16 -3.2 19 -3.8 22 M 3 11.4 C 3.6 16 3 20 3.6 24"), cord, .hood, width: 1) }
    }

    // MARK: Below the waist

    private mutating func below(_ f: Frame) {
        if d.family == .dress {
            let k = Skirt(d, waist: f.w, at: f.wy - 0.6)
            skirt(k, part: .below)
            if d.has(.apron) { let a = Skirt(d, waist: f.w * 0.62, at: f.wy - 0.4, short: 0.86); cloth(both("M 0 \(f.wy) L \(f.w * 0.6) \(f.wy) C \(f.w * 0.8) \(f.wy + 14) \(a.h * 0.66) \(a.end - 16) \(a.h * 0.62) \(a.end) C \(a.h * 0.4) \(a.end + 2) \(a.h * 0.2) \(a.end + 2) 0 \(a.end + 2)"), .apron, folds: false); bow(CGPoint(x: -f.w * 0.62, y: f.wy + 1), 3.6, .apron, tails: true) }
        } else {
            let g = Legs(d, waist: f.w, at: f.wy - 1, onto: true); let p = both("M 0 \(f.wy - 1) L \(f.w) \(f.wy - 1) " + g.right); cloth(p, .below); legLines(g, clip: p, part: .below)
            if d[.waist] == "bib" { line(curve("M \(-f.w - 2) \(f.wy + 4) C -8 \(f.wy + 5.4) 8 \(f.wy + 5.4) \(f.w + 2) \(f.wy + 4)"), ink(.below), .below, clip: p) }
        }
    }
    /// The second piece of a suit, hanging behind the first.
    private mutating func under(_ f: Frame) {
        let skirt = ["lehenga", "hanbok"].contains(d.form)
        guard skirt || ["suit", "salwar", "aodai", "pajamas"].contains(d.form) else { return }
        if skirt {
            let y: CGFloat = d.form == "hanbok" ? 38 : 56, end: CGFloat = 138, h: CGFloat = 38
            let p = both(d.form == "hanbok" ? "M 0 \(y) L 18 \(y) C 24 \(y + 20) \(h + 3) \(end - 40) \(h + 2) \(end) \(Self.wave(h + 2, end))" : "M 0 \(y) L 16.6 \(y) C 20 \(y + 12) \(h - 3) \(end - 26) \(h) \(end) \(Self.wave(h, end))"); cloth(p, .under); if d.form != "hanbok", d.has(.embroidery) { line(curve("M \(-h - 4) \(end - 4) C -10 \(end - 1) 10 \(end - 1) \(h + 4) \(end - 4)"), d.paint(.trim).color, .trim, width: 2.4, clip: p) }
            let m = CGMutablePath(); for t in [-0.8, -0.5, -0.2, 0.15, 0.45, 0.75] as [CGFloat] { m.addPath(curve("M \(16 * t) \(y + 2) C \(20 * t) \(y + 30) \(h * t) \(end - 40) \(h * t) \(end)")) }; line(m, ink(.under), .under, alpha: 0.5)
        } else {
            var q = Design(form: "trousers"); q[.leg] = d.form == "salwar" ? "balloon" : d.form == "aodai" ? "wide" : "straight"; q[.ends] = d.form == "salwar" ? "gathered" : "plain"
            let y: CGFloat = d.form == "suit" || d.form == "pajamas" ? 50 : 48, g = Legs(q, waist: 18, at: y, onto: false), p = both("M 0 \(y) L 18 \(y) " + g.right); cloth(p, .under); if d.form == "suit" { line(curve("M 11 \(y + 10) L 13.4 \(g.end) M -11 \(y + 10) L -13.4 \(g.end)"), ink(.under), .under, alpha: 0.6, clip: p) }; if d.form == "pajamas", d.has(.piping) { line(curve("M -30 \(g.end - 3) L 30 \(g.end - 3)"), d.paint(.trim).color, .trim, width: 1.4, clip: p) }
        }
    }
}
extension Design {
    var neckWraps: Bool { self[.neck] == "wrap" && !isStrappy && !["one", "off"].contains(self[.shoulders]) }
}
