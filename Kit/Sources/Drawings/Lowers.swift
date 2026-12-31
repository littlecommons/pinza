import CoreGraphics
import Foundation
import Model

/// The outline of a skirt from the waist down, for skirts and dresses.
struct Skirt {
    let w: CGFloat, y: CGFloat, end: CGFloat, style: String, hemStyle: String
    /// Half the width at the hem.
    var h: CGFloat
    /// From (w, y) down to the hem, and from there to the middle.
    var side = "", hem = ""
    /// The left side with its hem, where it isn't the same.
    var left: String?
    /// The back, where it is longer than the front.
    var behind: CGPath?

    init(_ d: Design, waist w: CGFloat, at y: CGFloat, short: CGFloat = 1) {
        self.w = w; self.y = y; style = d[.skirt]; hemStyle = d[.hem]
        let long: CGFloat = switch d[.length] { case "mini": 41; case "midi": 78; case "maxi": 94; case "floor": 106; default: 58 }
        let l = short * long; end = y + l
        let e = end
        func set(_ k: String) -> (h: CGFloat, side: (CGFloat) -> String, wavy: Bool) {
            switch k {
            case "straight": let h = w + 5.4; return (h, { "C \(w + 2) \(y + 7) \(w + 4.2) \(y + 14) \(w + 4.4) \(y + 22) L \(h) \($0)" }, false)
            case "pencil": let h = w - 1; return (h, { "C \(w + 2.4) \(y + 6) \(w + 5) \(y + 13) \(w + 5) \(y + 21) C \(w + 5) \(y + 31) \(h + 0.8) \($0 - 14) \(h) \($0)" }, false)
            case "full": let h = w + min(l * 0.44, 27); return (h, { "C \(w + 7) \(y + 6) \(h - 5) \($0 - l * 0.4) \(h) \($0)" }, true)
            case "pleated", "kilt": let h = w + min(l * 0.32, 22); return (h, { "C \(w + 2.4) \(y + 10) \(h - 3) \($0 - 18) \(h) \($0)" }, false)
            case "mermaid": let h = w + 17; return (h, { "C \(w + 4) \(y + 7) \(w + 5.4) \(y + 16) \(w + 4) \(y + l * 0.4) C \(w + 2) \(y + l * 0.62) \(w + 4) \(y + l * 0.76) \(h) \($0)" }, true)
            case "bubble": let h = w + 7; return (h, { "C \(w + 12) \(y + 8) \(w + 18) \($0 - 8) \(h) \($0)" }, false)
            case "tutu": let h = w + min(l * 0.5, 27); return (h, { "C \(w + 12) \(y + 5) \(h - 2) \($0 - l * 0.4) \(h) \($0)" }, true)
            case "tiered": let h = w + min(l * 0.36, 25); return (h, { "C \(w + 4) \(y + 8) \(h - 4) \($0 - 20) \(h) \($0)" }, true)
            default: let h = w + min(l * 0.3, 20); return (h, { "C \(w + 3) \(y + 12) \(h - 4) \($0 - 16) \(h) \($0)" }, k != "wrap")
            }
        }
        let s = set(style); h = s.h; let h = s.h
        func foot(_ e: CGFloat) -> String {
            if style == "pleated" || style == "kilt" { let n = style == "kilt" ? 6 : 5, step = h / CGFloat(n); return (0..<n).map { i in let x = h - step * CGFloat(i); return "L \(x - step * 0.55) \(e + 2.2) L \(x - step) \(e)" }.joined(separator: " ") }
            return s.wavy ? Tailor.wave(h, e) : "C \(h * 0.7) \(e + 1) \(h * 0.4) \(e + 1.2) 0 \(e + 1.2)"
        }
        switch hemStyle {
        case "highlow": side = s.side(e - 4); hem = "C \(h * 0.7) \(e - 8) \(h * 0.4) \(e - l * 0.3) 0 \(e - l * 0.32)"; behind = both("M 0 \(y + 2) L \(w - 1) \(y + 2) L \(h - 1) \(e - 5) C \(h) \(e + 2) \(h * 0.6) \(e + 7) 0 \(e + 7)")
        case "slanted": side = s.side(e + 5); hem = "L 0 \(e - 6)"; left = "\(s.side(e - 17)) L 0 \(e - 6)"
        case "points": let n = 3, step = h / CGFloat(n); side = s.side(e); hem = (0..<n).map { i in let x = h - step * CGFloat(i); return "L \(x - step * 0.5) \(e + 8) L \(x - step) \(e - 1)" }.joined(separator: " ")
        case "ruffled": side = s.side(e - 8); hem = "L 0 \(e - 7)"
        default: side = s.side(e); hem = foot(e)
        }
    }
    func path(from top: String) -> CGPath { both("\(top) \(side) \(hem)", left: left.map { "\(top) \($0)" }) }

    /// Pleats, tiers and folds.
    static func lines(_ t: inout Tailor, _ k: Skirt, clip: CGPath, part: Part) {
        let (w, y, e, h) = (k.w, k.y, k.end, k.h), l = e - y, ink = t.ink(part), m = CGMutablePath()
        switch k.style {
        case "pleated": for n in -5...5 { let q = CGFloat(n) / 5.6; m.addPath(curve("M \(w * q) \(y + 1) C \(w * q * 1.1) \(y + l * 0.4) \(h * q) \(e - l * 0.3) \(h * q) \(e + 2)")) }; t.line(m, ink, part, alpha: 0.7, clip: clip)
        case "kilt": for n in -6 ... -1 { let q = CGFloat(n) / 6.4; m.addPath(curve("M \(w * q) \(y + 1) L \(h * q) \(e + 2)")) }; m.addPath(curve("M \(w * 0.5) \(y) C \(w * 0.6) \(y + 20) \(h * 0.6) \(e - 12) \(h * 0.62) \(e + 3)")); t.line(m, ink, part, alpha: 0.75, clip: clip); t.fringe(curve("M \(w * 0.52) \(y + 8) C \(w * 0.6) \(y + 20) \(h * 0.6) \(e - 12) \(h * 0.61) \(e - 4)"), length: 0.1, part: part); let pin = curve("M \(h * 0.52) \(e - 17) L \(h * 0.5) \(e - 10)"); t.line(pin, t.ink(.metal), .metal, width: 2); t.line(pin, t.d.paint(.metal).color, .metal, width: 1.1)
        case "wrap": m.addPath(curve("M \(w * 0.7) \(y) C \(w * 0.4) \(y + l * 0.3) \(w * 0.2) \(y + l * 0.6) \(-w * 0.5) \(e + 3)")); m.addPath(curve("M \(w * 0.8) \(y + 2) C \(w * 0.6) \(y + 14) \(w * 0.2) \(y + 20) \(-w * 0.5) \(y + 24) M \(w * 0.84) \(y + 3) C \(w * 0.8) \(y + 22) \(w * 0.4) \(y + 34) 0 \(y + 42)")); t.line(m, ink, part, alpha: 0.75, clip: clip)
        case "straight", "pencil": if k.hemStyle != "slit" { t.line(curve("M 0 \(e - min(15, l * 0.28)) L 0 \(e + 2)"), ink, part, alpha: 0.7, clip: clip) }
        case "bubble": for q in [-0.7, -0.35, 0, 0.35, 0.7] as [CGFloat] { m.addPath(curve("M \(w * q) \(y + 1) L \(w * q * 1.2) \(y + 8) M \(h * q) \(e + 1) L \((w + 12) * q) \(e - 9)")) }; t.line(m, ink, part, alpha: 0.6, clip: clip)
        case "tiered", "tutu": break
        default: t.line(curve("M \(h * 0.3) \(e + 1) C \(h * 0.28) \(e - l * 0.25) \(w * 0.55) \(y + l * 0.5) \(w * 0.45) \(y + l * 0.34) M \(-h * 0.42) \(e + 1) C \(-h * 0.4) \(e - l * 0.25) \(-w * 0.8) \(y + l * 0.42) \(-w * 0.66) \(y + l * 0.24)" + (k.style == "full" ? " M \(h * 0.68) \(e) C \(h * 0.6) \(e - l * 0.4) \(w * 0.9) \(y + l * 0.3) \(w * 0.8) \(y + 4) M \(-h * 0.1) \(e + 1) C \(-h * 0.1) \(e - l * 0.4) \(-w * 0.2) \(y + l * 0.3) \(-w * 0.2) \(y + 4)" : "")), ink, part, alpha: 0.6, clip: clip)
        }
        if k.hemStyle == "slit" { let x = h * 0.52, p = curve("M \(x - 1) \(e + 4) L \(x) \(e - l * 0.44) L \(x + 5) \(e + 4) Z"); t.fill(p, t.d.paint(.lining).color, .lining, clip: clip); t.line(p, ink, part, clip: clip) }
        if k.hemStyle == "ruffled" { let y = e - 8, p = both("M 0 \(y - 0.6) L \(h) \(y - 1) C \(h + 2) \(y + 2) \(h + 3) \(y + 5) \(h + 3.4) \(y + 8) \(Tailor.frill(h + 3.4, y + 8))"); t.cloth(p, part, folds: false); let g = CGMutablePath(); for q in stride(from: -0.9, through: 0.9, by: 0.2) { g.addPath(curve("M \(h * q) \(y) L \((h + 2) * q) \(y + 5)")) }; t.line(g, ink, part, alpha: 0.55) }
        if t.d.has(.lace) { let y = e + (k.hemStyle == "highlow" ? -l * 0.32 : 1); if k.hemStyle != "highlow" { t.cloth(Tailor.scallops(from: CGPoint(x: -h, y: y), to: CGPoint(x: h, y: y), 4), .trim, folds: false) } }
        if t.d.has(.fringe) { t.fringe(curve("M \(-h + 1) \(e) L \(h - 1) \(e)"), length: 8, part: part) }
        if t.d.has(.embroidery) { t.line(curve("M \(-h - 2) \(e - 5) C -8 \(e - 3.4) 8 \(e - 3.4) \(h + 2) \(e - 5) M \(-h - 2) \(e - 9.4) C -8 \(e - 7.8) 8 \(e - 7.8) \(h + 2) \(e - 9.4)"), t.d.paint(.trim).color, .trim, width: 1.2, clip: clip) }
        if t.d.has(.piping), t.d.family != .upper { t.line(curve("M \(-h - 2) \(e - 1) C -8 \(e + 0.6) 8 \(e + 0.6) \(h + 2) \(e - 1)"), t.d.paint(.trim).color, .trim, width: 2, clip: clip) }
    }
}

/// The outline of two legs, from the waist down.
struct Legs {
    let end: CGFloat, crotch: CGFloat, outer: CGFloat, inner: CGFloat, at: CGFloat, style: String
    var right: String
    init(_ d: Design, waist w: CGFloat, at y: CGFloat, onto: Bool) {
        style = d[.leg]; at = y
        let rise: CGFloat = style == "harem" ? 58 : onto ? 30 : d[.top] == "high" ? 33 : d[.top] == "low" ? 20 : 27, c = y + rise, tall: CGFloat = (onto ? 3 : d[.top] == "high" ? 4 : d[.top] == "low" ? -6 : 0) + (style == "baggy" ? 3 : 0)
        let long: CGFloat = switch d[.length] { case "micro": 33; case "short": 42; case "knee": 55; case "capri": 72; case "cropped": 86; case "extra": 106; default: 100 }
        let l = long + tall
        end = y + l; crotch = min(c, y + l - 4); let c2 = crotch, e = end, hip = w + (style == "baggy" ? 8 : style == "tapered" ? 6.4 : style == "skinny" ? 3.4 : 4.6), flares = style == "flared" || style == "bootcut"
        let full: (CGFloat, CGFloat, CGFloat) = switch style { case "skinny": (6.8, 13.8, 17.4); case "baggy": (3, 29, 28.4); case "bootcut": (5.4, 23.4, 18.8); case "slim": (6, 17.8, 20.4); case "wide": (2.6, 32, 28); case "flared": (4.4, 30.4, 19.2); case "tapered": (6.4, 16.4, 24.4); case "barrel": (6.4, 18.6, 30); case "harem": (9, 17, 33); case "balloon": (6, 19, 31); default: (4.4, 23, 23.4) }
        // Where the leg is cut off early it is still as wide as it would be there.
        let t = max(min((e - c2) / (y + 100 - c2), 1), 0.08), knee = full.2, bow = ["barrel", "harem", "balloon"].contains(style)
        var o = bow ? full.1 + (1 - t) * 9 : t < 0.5 ? hip + (knee - hip) * (t * 2) + (style == "wide" ? 3 : 0) : knee + (full.1 - knee) * (t * 2 - 1), i = 0.9 + (full.0 - 0.9) * (style == "wide" ? 1 : t * 0.9 + 0.1)
        if t < 0.45, ["straight", "wide", "flared", "bootcut", "baggy"].contains(style) { o = max(o, hip + 1.8) }
        outer = o; inner = i; let k = c2 + (e - c2) * 0.45
        let hips = "C \(w + 1.6) \(y + 5) \(hip) \(y + 12) \(hip) \(y + 18)"
        let out: String = flares && t > 0.8 ? "C \(hip + 0.6) \(c2) \(knee) \(k - 12) \(knee) \(k) C \(knee + 0.4) \(k + 14) \(o - 3) \(e - 16) \(o) \(e)" : bow ? "C \(hip + 3) \(y + 26) \(knee + 3) \(k - 6) \(knee + 1) \(k + 8) C \(knee) \(k + 20) \(o + 3) \(e - 8) \(o) \(e)" : "C \(hip + (style == "wide" ? 3 : 0.8)) \(c2) \((hip + o) / 2 + (o > hip ? 1 : 0)) \(k) \(o) \(e)"
        let back = flares && t > 0.8 ? "C 6.4 \(e - 16) 8 \(k + 14) 7.4 \(k) C 6 \(k - 14) 2 \(c2 + 8) 0 \(c2)" : style == "harem" ? "C \(i - 1) \(e - 14) 5 \(c2 + 6) 0 \(c2)" : "C \(i - 0.6) \(k) 1.4 \(c2 + 6) 0 \(c2)"
        let slit = d[.ends] == "split" ? "L \(o - 4) \(e + 0.2) L \(o - 1.6) \(e - min(14, l * 0.2)) L \(o - 5.4) \(e + 0.3) " : ""
        right = d[.ends] == "feet" ? "\(hips) \(out) C \(o + 1) \(e + 3) \(o + 5) \(e + 5) \(o + 6) \(e + 7) C \(o + 5) \(e + 9.6) \(o - 2) \(e + 9.6) \(i + 1) \(e + 8) L \(i) \(e + 0.8) \(back)" : "\(hips) \(out) \(slit)L \(i) \(e + 0.8) \(back)"
    }
}

extension Tailor {
    mutating func skirt(_ k: Skirt, part: Part) {
        let (w, y, e, h) = (k.w, k.y, k.end, k.h)
        if let b = k.behind { cloth(b, .lining, folds: false) }
        if d.has(.train) { cloth(curve("M \(-w) \(y + 8) L \(w) \(y + 8) C \(h) \(e - 40) \(h + 6) \(e - 14) \(h + 25) \(e + 5) C \(h + 10) \(e + 11) \(-h * 0.5) \(e + 10) \(-h) \(e) Z"), part) }
        if k.style == "tiered" {
            // From the lowest to the highest, each gathered under the one above.
            let n = e - y > 60 ? 4 : 3
            for i in stride(from: n - 1, through: 0, by: -1) {
                let a = y + (e - y) * CGFloat(i) / CGFloat(n), b = y + (e - y) * CGFloat(i + 1) / CGFloat(n), x0 = w + (h - w) * CGFloat(i) / CGFloat(n) * 0.92, x1 = w + (h - w) * CGFloat(i + 1) / CGFloat(n) + 1.4
                let p = both("M 0 \(a) L \(x0) \(a) C \(x0 + 1.6) \(a + 4) \(x1 - 0.4) \(b - 6) \(x1) \(b) \(Self.frill(x1, b + 0.6))"); cloth(p, part, folds: i == 0)
                let m = CGMutablePath(); for q in stride(from: -0.88, through: 0.9, by: 0.22) { m.addPath(curve("M \(x0 * q) \(a + (i == 0 ? 2 : 0.6)) L \(x1 * q) \(a + (b - a) * 0.42)")) }; line(m, ink(part), part, alpha: 0.5)
            }
            if d.has(.lace) { let x = h + 1; cloth(Self.scallops(from: CGPoint(x: -x, y: e + 1.4), to: CGPoint(x: x, y: e + 1.4), 4), .trim, folds: false) }
            if part == .body { print(on: k.path(from: "M 0 \(y) L \(w) \(y)")) }
            return
        }
        if k.style == "tutu" {
            for (i, q) in [1.0, 0.94, 0.86].enumerated() { let x = h * CGFloat(q), b = y + (e - y) * (1 - CGFloat(i) * 0.09); var p = d.paint(part); p.fabric = .sheer; cloth(both("M 0 \(y) L \(w) \(y) C \(w + 12) \(y + 5) \(x - 2) \(b - (e - y) * 0.4) \(x) \(b) \(Self.frill(x, b))"), part, folds: false, paint: p) }
            let m = CGMutablePath(); for q in stride(from: -0.9, through: 0.9, by: 0.15) { m.addPath(curve("M \(w * q) \(y + 1) C \(w * q * 1.6) \(y + 8) \(h * q) \(e - 20) \(h * q) \(e - 2)")) }; line(m, ink(part), part, alpha: 0.35); if part == .body { print(on: k.path(from: "M 0 \(y) L \(w) \(y)")) }; return
        }
        let p = k.path(from: "M 0 \(y) L \(w) \(y)"); cloth(p, part); if part == .body { print(on: p) }; Skirt.lines(&self, k, clip: p, part: part)
    }

    /// Ends of the legs, side stripes, rips and creases.
    mutating func legLines(_ g: Legs, clip: CGPath, part: Part) {
        let e = g.end, o = g.outer, i = g.inner, ink = ink(part), wide = CGPath(rect: CGRect(x: -70, y: e - 14, width: 140, height: 30), transform: nil)
        func two(_ p: CGPath) -> CGPath { p + p.flipped }
        switch d[.ends] {
        case "turned": let p = curve("M \(i - 1) \(e - 5) L \(o + 1) \(e - 5.6) L \(o + 1.2) \(e + 0.4) L \(i - 1) \(e + 1.2) Z"); let q = d.paint(.cuffs), t = d.paints["cuffs"] == nil && q.fabric == .denim ? Paint(q.color.mixed(with: .named("white"), 0.42), .denim) : q; cloth(p, .cuffs, folds: false, paint: t); cloth(p.flipped, .cuffs, folds: false, paint: t)
        case "ribbed": let p = curve("M \(i) \(e - 6) L \(o) \(e - 6) L \(o - 1.4) \(e + 0.6) L \(i + 1) \(e + 1) Z"); for q in [p, p.flipped] { cloth(q, .cuffs, folds: false) }; let m = CGMutablePath(); for x in stride(from: i + 1.6, to: o - 1, by: 2.1) { m.addPath(curve("M \(x) \(e - 4.6) L \(x) \(e - 0.4)")) }; line(two(m), self.ink(.cuffs), .cuffs, alpha: 0.5)
        case "gathered": let m = CGMutablePath(); m.addPath(curve("M \(i - 1) \(e - 3.4) L \(o + 1) \(e - 3.4)")); for x in stride(from: i + 1, to: o, by: 2.4) { m.addPath(curve("M \(x) \(e - 1) L \(x) \(e - 9)")) }; line(two(m), ink, part, alpha: 0.7, clip: clip)
        case "frayed": fringe(two(curve("M \(i + 0.4) \(e + 0.4) L \(o - 0.2) \(e)")), length: 3, part: part, step: 0.9)
        case "lace": for (a, b) in [(CGPoint(x: i, y: e + 1), CGPoint(x: o, y: e + 0.6)), (CGPoint(x: -o, y: e + 0.6), CGPoint(x: -i, y: e + 1))] { cloth(Self.scallops(from: a, to: b, 3.4), .trim, folds: false) }
        case "feet": line(two(curve("M \(i) \(e + 1) C \(i + 3) \(e + 3) \(o - 2) \(e + 3) \(o) \(e + 1)")), ink, part, alpha: 0.4, clip: clip)
        default: if d.has(.stitches) { line(curve("M -50 \(e - 2.6) L 50 \(e - 2.6)"), d.paint(part).color.mixed(with: Tint(hex: 0xE0A048), 0.62), part, clip: clip) } else if g.style != "skinny" { line(curve("M -50 \(e - 2.6) L 50 \(e - 2.6)"), ink, part, alpha: 0.45, clip: clip) }
        }
        _ = wide
        if g.style == "harem" || g.style == "balloon" { line(two(curve("M 6 \(g.at + 6) C 9 \(g.at + 26) 13 \(g.at + 44) 12 \(e - 26) M 16 \(g.at + 8) C 22 \(g.at + 30) 25 \(g.at + 50) 20 \(e - 18)")), ink, part, alpha: 0.5, clip: clip) }
        // Where there is too much of it, it lies in folds above the shoe.
        if g.style == "baggy" { let m = CGMutablePath(); for (k, a, b) in e - g.crotch > 40 ? [(5.0, 0.14, 0.62), (9.6, 0.4, 0.92), (14.6, 0.12, 0.5)] : [] as [(CGFloat, CGFloat, CGFloat)] { m.addPath(curve("M \(i + (o - i) * a) \(e - k - 1.6) C \(i + (o - i) * (a + 0.16)) \(e - k + 1) \(i + (o - i) * (b - 0.16)) \(e - k + 1) \(i + (o - i) * b) \(e - k - 1.6)")) }; m.addPath(curve("M 21 \(g.at + 15) C 19 \(g.at + 24) 14 \(g.crotch + 2) 8 \(g.crotch + 4)")); line(two(m), ink, part, alpha: 0.55, clip: clip) }
        if d.has(.pleats) { line(two(curve("M 9 \(g.at + 5) L 10 \(g.at + 17) M 12.6 \(g.at + 5) L 13 \(g.at + 14) M 10.4 \(g.at + 18) C 12 \(g.at + 40) \((o + i) / 2) \(e - 30) \((o + i) / 2) \(e)")), ink, part, alpha: 0.65, clip: clip) }
        if d.has(.sidestripe) { stripes(two(curve("M \(g.at < 1 ? 19 : 19) \(g.at) C 25 \(g.at + 14) \((o + 23) / 2) \(g.crotch + 10) \(o - 2.2) \(e + 1)")), clip) }
        if d.has(.reflective) { for y in [e - 20, e - 28] { line(curve("M -60 \(y) L 60 \(y)"), Tint(hex: 0xD9DCDC), .trim, width: 2.6, clip: clip) } }
        if d.has(.cargo), e - g.crotch > 14 { let y = min(g.crotch + 12, e - 19), x = (o + 20) / 2 - 3; for m in [1, -1] as [CGFloat] { let p = box(m * x - 6, y, 12, 15, 1.4); cloth(p, .pockets, folds: false); let q = box(m * x - 6.6, y - 1, 13.2, 5, 1); cloth(q, .pockets, folds: false); fill(dot(m * x, y + 2.4, 0.8), d.paint(.closing).color, .closing) } }
        if d.has(.rips) { let h = e - g.crotch, m = (i + o) / 2 + 1; for (x, y, w) in [(m, g.crotch + h * 0.4, 9.0), (-m + 1, g.crotch + h * 0.5, 8), (-m, g.crotch + h * 0.24, 6)] as [(CGFloat, CGFloat, CGFloat)] where h > 20 || w > 8 { let p = curve("M \(x - w / 2) \(y) C \(x - w * 0.2) \(y - 2.6) \(x + w * 0.3) \(y - 2) \(x + w / 2) \(y + 0.4) C \(x + w * 0.2) \(y + 2.4) \(x - w * 0.3) \(y + 2.8) \(x - w / 2) \(y) Z"); fill(p, Tint(hex: 0xE3C4A8), nil, clip: clip); let t = CGMutablePath(); for k in [-0.8, 0.2, 1.1] as [CGFloat] { t.addPath(curve("M \(x - w / 2) \(y + k) L \(x + w / 2) \(y + k + 0.3)")) }; line(t, d.paint(part).color.mixed(with: .named("white"), 0.75), part, width: 0.7, clip: p); line(p, ink, part) } }
        if d.has(.embroidery) { for x in [-1, 1] as [CGFloat] { let c = CGPoint(x: x * (o - 5), y: e - 16); let m = CGMutablePath(); for n in 0..<5 { let a = CGFloat(n) * 72 * .pi / 180; m.addPath(dot(c.x + cos(a) * 1.8, c.y + sin(a) * 1.8, 1.4)) }; fill(m, d.paint(.trim).color, .trim, clip: clip); line(curve("M \(c.x) \(c.y + 3) C \(c.x + x) \(c.y + 7) \(c.x - x) \(c.y + 10) \(c.x) \(c.y + 14)"), d.paint(.trim).color, .trim, clip: clip) } }
        if d.has(.fringe) { fringe(two(curve("M \(o - 0.4) \(g.crotch + 8) L \(o - 0.4) \(e - 4)")), length: 5, part: part) }
        if d.has(.lace), d[.ends] != "lace", d.family == .trousers { for (a, b) in [(CGPoint(x: i, y: e + 1), CGPoint(x: o, y: e + 0.6)), (CGPoint(x: -o, y: e + 0.6), CGPoint(x: -i, y: e + 1))] { cloth(Self.scallops(from: a, to: b, 3.4), .trim, folds: false) } }
        if d.has(.piping), d.family == .trousers { line(two(curve("M \(20) \(g.at + 2) C 25 \(g.at + 14) \((o + 24) / 2) \(g.crotch + 10) \(o - 0.6) \(e + 1)")), d.paint(.trim).color, .trim, width: 1.1, clip: clip) }
    }

    /// Trousers and skirts, held at the waist.
    mutating func lower() {
        let isSkirt = d.family == .skirt, top = d[.top], bib = top == "bib"
        // A bib and its straps are above the waist, so everything moves down.
        let y: CGFloat = bib ? 33 : top == "paperbag" ? 5 : 0, w: CGFloat = top == "low" ? 19.6 : isSkirt ? 16.6 : d[.leg] == "skinny" ? 16.6 : 18.4
        if !bib { fill(curve("M \(-w) \(y) C -8 \(y - 1.6) 8 \(y - 1.6) \(w) \(y) L \(w) \(y + 2) L \(-w) \(y + 2) Z"), d.paint(.lining).color, .lining); line(curve("M \(-w) \(y) C -8 \(y - 1.6) 8 \(y - 1.6) \(w) \(y)"), ink(), .hem) }
        let clip: CGPath
        if isSkirt { let k = Skirt(d, waist: w, at: y); skirt(k, part: .body); clip = ["tiered", "tutu"].contains(k.style) ? CGPath(rect: CGRect(x: -w - 3, y: y, width: w * 2 + 6, height: 120), transform: nil) : k.path(from: "M 0 \(y) L \(w) \(y)") }
        else {
            let g = Legs(d, waist: w, at: y, onto: false); clip = both("M 0 \(y) L \(w) \(y) " + g.right); cloth(clip, .body); shade(clip, d.paint.color, .body, amount: 0.03); print(on: clip); legLines(g, clip: clip, part: .body)
            if d.has(.slant), !["elastic", "drawstring", "bib"].contains(top) || true { line(curve("M \(w - 6) \(y + 6) L \(w - 1) \(y + 19) M \(-w + 6) \(y + 6) L \(-w + 1) \(y + 19)"), welt, .pockets, alpha: 0.9, clip: clip) }
            if d.has(.jeans) { let t = d.has(.stitches) ? d.paint.color.mixed(with: Tint(hex: 0xE0A048), 0.62) : welt; for k in [0, 1.5] as [CGFloat] { line(curve("M \(8 + k) \(y + 5.8) C \(9 + k) \(y + 12 - k) \(14 + k) \(y + 14.6 - k) 25 \(y + 14.8 - k) M \(-8 - k) \(y + 5.8) C \(-9 - k) \(y + 12 - k) \(-14 - k) \(y + 14.6 - k) -25 \(y + 14.8 - k)"), t, .pockets, clip: clip) } }
        }
        if isSkirt, d.has(.slant) { line(curve("M \(w - 5) \(y + 6) L \(w + 1) \(y + 18) M \(-w + 5) \(y + 6) L \(-w - 1) \(y + 18)"), welt, .pockets, alpha: 0.9, clip: clip) }
        if d.has(.patch) { for x in [-12, 12] as [CGFloat] { let p = curve("M \(x - 6) \(y + 13) L \(x + 6) \(y + 13) L \(x + 6) \(y + 24) C \(x + 6) \(y + 27) \(x - 6) \(y + 27) \(x - 6) \(y + 24) Z"); cloth(p, .pockets, folds: false) } }
        if isSkirt, d.has(.cargo) { for x in [-14, 14] as [CGFloat] { let p = box(x - 6, y + 20, 12, 14, 1.4); cloth(p, .pockets, folds: false); let q = box(x - 6.6, y + 19, 13.2, 5, 1); cloth(q, .pockets, folds: false) } }
        // How it closes in front.
        let t = d.paint(.closing).color, thread = d.has(.stitches) ? d.paint.color.mixed(with: Tint(hex: 0xE0A048), 0.62) : ink(), end = isSkirt ? Skirt(d, waist: w, at: y).end : 0
        switch d[.closing] {
        case "fly" where !isSkirt: line(curve("M 0 \(y + 5.4) L 0 \(y + 25) C 0 \(y + 25) 3.4 \(y + 24) 3.8 \(y + 19) L 3.8 \(y + 5.8)"), thread, .closing, alpha: 0.9, clip: clip)
        case "buttons": if isSkirt { line(curve("M -1.9 \(y) L -1.9 \(end + 4) M 1.9 \(y) L 1.9 \(end + 4)"), ink(), .closing, alpha: 0.7, clip: clip) } else { line(curve("M 2.6 \(y + 5) L 2.6 \(y + 24)"), ink(), .closing, clip: clip) }; let n = isSkirt ? max(Int((end - y) / 9), 3) : 4, z = isSkirt ? end - 5 : y + 21; for i in 0...n { let v = y + 7 + (z - y - 7) * CGFloat(i) / CGFloat(n); fill(dot(0, v, 1.1), t, .closing); line(dot(0, v, 1.1), Pen.ink(for: t), .closing, alpha: 0.5) }
        case "zip": let p = curve("M 0 \(y + 5) L 0 \(isSkirt ? end + 2 : y + 24)"); line(p, ink(), .closing, width: 1.9, clip: clip); line(p, d.paint(.metal).color, .closing, width: 0.8, clip: clip)
        case "side": for i in 0..<4 { let v = y + 6 + CGFloat(i) * 7; fill(dot(-w + 4 - CGFloat(i) * 0.7, v, 1.1), t, .closing) }; line(curve("M \(-w + 6) \(y) L \(-w + 3.4) \(y + 34)"), ink(), .closing, alpha: 0.7, clip: clip)
        case "tie": bow(CGPoint(x: 0, y: y + 3), 4, .closing, tails: true, paint: d.paints["closing"] ?? d.paint)
        default: break
        }
        // The waistband.
        let deep: CGFloat = top == "high" ? 8 : 4.6
        func band(_ h: CGFloat) -> CGPath { curve("M \(-w - 6) \(y - 3) L \(w + 6) \(y - 3) L \(w + 6) \(y + h) C 8 \(y + h + 1.4) -8 \(y + h + 1.4) \(-w - 6) \(y + h) Z").intersection(clip) }
        func gathers(_ a: CGFloat, _ b: CGFloat) { let m = CGMutablePath(); for x in stride(from: -w + 1.4, to: w, by: 2.2) { m.addPath(curve("M \(x) \(y + a) L \(x * 1.02) \(y + b)")) }; line(m, ink(.hem), .hem, alpha: 0.55, clip: clip) }
        let edge = curve("M \(-w - 5) \(y + deep) C -8 \(y + deep + 1.4) 8 \(y + deep + 1.4) \(w + 5) \(y + deep)")
        switch top {
        case "bib": overlay(band(4.6), .hem, clip: clip); line(edge, ink(.hem), .hem, clip: clip); cloth(both("M 0 \(y - 21) L 10.4 \(y - 21) C 11 \(y - 13) 12 \(y - 6) 16 \(y + 0.6) L 0 \(y + 1.6)"), .body, folds: false); for m in [1, -1] as [CGFloat] { cord(curve("M \(m * 8.6) \(y - 19) C \(m * 9) \(y - 26) \(m * 10) \(y - 30) \(m * 11) \(y - 34)"), .body, width: 2.6); let b = box(m * 8.6 - 1.8, y - 21, 3.6, 4, 0.9); fill(b, d.paint(.metal).color, .metal); line(b, ink(.metal), .metal) }
        case "elastic", "drawstring": overlay(band(5), .hem, clip: clip); line(edge, ink(.hem), .hem, clip: clip); gathers(0.8, 5.6); if top == "drawstring" { let c = d.paint.color.mixed(with: Tint(hex: 0xF8F5EE), 0.75); let p = curve("M -2 \(y + 4) C -3 \(y + 9) -2.4 \(y + 12) -3.4 \(y + 16) M 2 \(y + 4) C 2.6 \(y + 9) 2 \(y + 13) 3 \(y + 18)"); line(p, Pen.ink(for: c), .closing, width: 1.8); line(p, c, .closing, width: 1.1) }
        case "paperbag": let p = both("M 0 \(y - 4.6) L 2 \(y - 5.4) L 5 \(y - 4) L 8 \(y - 5.2) L 11 \(y - 4) L 14 \(y - 5.2) L \(w + 1.4) \(y - 4.4) L \(w) \(y + 1) L 0 \(y + 1.6)"); cloth(p, .hem, folds: false); overlay(band(4.6), .hem, clip: clip); gathers(-3, 1); gathers(5, 12); line(edge, ink(.hem), .hem, clip: clip)
        case "yoke": line(curve("M \(-w - 6) \(y + 9) L 0 \(y + 16) L \(w + 6) \(y + 9)"), ink(), .hem, clip: clip); line(edge, ink(.hem), .hem, clip: clip)
        default: overlay(band(deep), .hem, clip: clip); line(edge, ink(.hem), .hem, clip: clip)
        }
        if ["fly", "buttons"].contains(d[.closing]), !["elastic", "drawstring", "bib"].contains(top), !isSkirt { let c = d.has(.stitches) ? Tint(hex: 0xCDB26C) : t; fill(dot(0, y + deep * 0.58, 1.1), d.paints["closing"]?.color ?? c, .closing); if top == "high" { fill(dot(0, y + 2.2, 1.1), d.paints["closing"]?.color ?? c, .closing) } }
        if d.has(.jeans) || d.has(.stitches) { let m = CGMutablePath(); for x in [-13, -6.4, 6.4, 13] as [CGFloat] { m.addPath(box(x - 0.8, y - 0.6, 1.6, deep + 1.8, 0.6)) }; fill(m, d.paint(.hem).color, .hem); line(m, ink(.hem), .hem) }
        switch d[.belt] {
        case "leather": let p = curve("M \(-w - 6) \(y + 0.8) C -8 \(y + 2) 8 \(y + 2) \(w + 6) \(y + 0.8) L \(w + 6) \(y + 4.4) C 8 \(y + 5.6) -8 \(y + 5.6) \(-w - 6) \(y + 4.4) Z").intersection(clip); cloth(p, .belt, folds: false); let q = box(-3, y + 0.6, 6, 5.8, 1.1); line(q, ink(.metal), .metal, width: 2.1); line(q, d.paint(.metal).color, .metal, width: 1.2)
        case "tie": let p = curve("M \(-w - 6) \(y + 1) L \(w + 6) \(y + 1) L \(w + 6) \(y + 4.6) C 8 \(y + 5.8) -8 \(y + 5.8) \(-w - 6) \(y + 4.6) Z").intersection(clip); cloth(p, .belt, folds: false); bow(CGPoint(x: -3, y: y + 3.4), 4, .belt, tails: true)
        case "rope": cord(curve("M \(-w) \(y + 3) C -8 \(y + 4.4) 8 \(y + 4.4) \(w) \(y + 3)"), .belt, width: 1.8); cord(curve("M -2 \(y + 4) C -4 \(y + 11) -2 \(y + 14) -4 \(y + 20) M -1 \(y + 4) C 1 \(y + 10) -1 \(y + 14) 1 \(y + 18)"), .belt, width: 1.4)
        case "chain": let m = CGMutablePath(); for x in stride(from: -w + 1, through: w - 1, by: 2.6) { m.addPath(dot(x, y + 5.6 - x * x * 0.006, 1.3)) }; line(m, ink(.belt), .belt, width: 1.3); line(m, d.paint(.belt).color, .belt, width: 0.7)
        default: break
        }
        if d.has(.studs) { let m = CGMutablePath(); for x in stride(from: -w + 2.4, to: w, by: 3.4) { m.addPath(dot(x, y + deep + 3, 0.75)) }; fill(m, d.paint(.metal).color, .metal, clip: clip); line(m, ink(.metal), .metal, alpha: 0.7, clip: clip) }
        if isSkirt, d.has(.ruffles) { for q in [0.4, 0.7] as [CGFloat] { let k = Skirt(d, waist: w, at: y), v = y + (k.end - y) * q, x = w + (k.h - w) * q + 1; cloth(both("M 0 \(v) L \(x) \(v) L \(x + 1.4) \(v + 6) \(Self.frill(x + 1.4, v + 6))"), .trim, folds: false, paint: d.paints["trim"] ?? d.paint) } }
    }
}
