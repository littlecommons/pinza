import CoreGraphics
import Foundation
import Model

extension CGPath {
    /// Every point, and every point that bends a curve, put somewhere else.
    /// In smaller pieces, so that a long straight line can bend too.
    func mapped(_ f: (CGPoint) -> CGPoint) -> CGPath {
        let m = CGMutablePath(); var now = CGPoint.zero, start = CGPoint.zero
        func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
        func straight(_ b: CGPoint) { let n = max(Int(hypot(b.x - now.x, b.y - now.y) / 3), 1), a = now; for i in 1...n { m.addLine(to: f(mix(a, b, CGFloat(i) / CGFloat(n)))) }; now = b }
        func bent(_ c: CGPoint, _ d: CGPoint, _ b: CGPoint) {
            let n = max(Int((hypot(c.x - now.x, c.y - now.y) + hypot(d.x - c.x, d.y - c.y) + hypot(b.x - d.x, b.y - d.y)) / 6), 1); var a = now, c = c, d = d
            for i in 0..<n { let t = 1 / CGFloat(n - i), p = mix(a, c, t), q = mix(c, d, t), r = mix(d, b, t), u = mix(p, q, t), v = mix(q, r, t), w = mix(u, v, t); m.addCurve(to: f(w), control1: f(p), control2: f(u)); a = w; c = v; d = r }
            now = b
        }
        applyWithBlock { e in
            let p = e.pointee.points
            switch e.pointee.type {
            case .moveToPoint: m.move(to: f(p[0])); now = p[0]; start = p[0]
            case .addLineToPoint: straight(p[0])
            case .addQuadCurveToPoint: let a = now, c = p[0], b = p[1]; bent(mix(a, c, 2 / 3), mix(b, c, 2 / 3), b)
            case .addCurveToPoint: bent(p[0], p[1], p[2])
            case .closeSubpath: if hypot(start.x - now.x, start.y - now.y) > 0.01 { straight(start) }; m.closeSubpath(); now = start
            @unknown default: break
            }
        }
        return m
    }
}

extension Tailor {
    /// The same thing twice, the far one a little darker.
    mutating func pair(_ dx: CGFloat, _ dy: CGFloat, _ draw: (inout Tailor) -> Void) {
        var one = Tailor(d); draw(&one); one.layers = one.warped(one.layers); var t = CGAffineTransform(translationX: dx, y: dy)
        layers += one.layers.map { l in var n = l; n.path = l.path.copy(using: &t)!; n.clip = l.clip?.copy(using: &t); n.tint = l.tint.mixed(with: Self.shadow, 0.16); return n } + one.layers
    }

    /// What a shoe is built on: how thick its sole is, how high its heel and how tall its shaft.
    struct Last {
        let thick, rise, tall, base: CGFloat, isPointed: Bool
        init(_ d: Design) {
            let plain: CGFloat = switch d[.sole] { case "rubber": 3.4; case "chunky": 5.6; case "lug": 4.2; case "cork": 3.2; case "rope": 3; default: 1.3 }
            thick = plain + (d[.heel] == "platform" ? 3.4 : 0); base = 10 - thick; isPointed = d[.toe] == "pointed"
            rise = switch d[.heel] { case "low": 2.2; case "block": 6.4; case "high": 8; case "thin": 10; case "wedge": 7; case "platform": 1.6; default: 0 }
            tall = switch d[.shaft] { case "ankle": 21; case "high": 27; case "calf": 34; case "knee": 47; case "thigh": 68; default: 0 }
        }
        /// Where the upper meets the sole.
        func seam(_ x: CGFloat) -> CGFloat { base - rise * Self.soft((5 - x) / 15) }
        /// From flat to where it really is.
        func on(_ p: CGPoint) -> CGPoint {
            var q = p; if isPointed, q.x > 6 { q.y *= 1 - 0.028 * (q.x - 6); q.x += (q.x - 6) * 0.36 }
            return CGPoint(x: q.x, y: q.y + seam(q.x))
        }
        /// From 0 to 1, starting and ending gently.
        static func soft(_ v: CGFloat) -> CGFloat { let t = min(max(v, 0), 1); return t * t * (3 - 2 * t) }
    }

    /// A shoe from the side. The upper is written as if the foot were flat, with the sole at 0, the heel at -14 and the toes at 15,
    /// and then lifted onto its heel.
    mutating func shoes() {
        let cover = d[.cover], toe = d[.toe], heel = d[.heel], sole = d[.sole], fasten = d[.fasten]
        let last = Last(d), thick = last.thick, rise = last.rise, tall = last.tall, isBoot = tall > 0 && ["closed", "sneaker", "sporty"].contains(cover)
        /// From flat to where it really is.
        func on(_ p: CGPath) -> CGPath { p.mapped(last.on) }
        func c(_ s: String) -> CGPath { on(curve(s)) }
        pair(isBoot ? 6.6 : 5.4, -4.2) { t in
            let main = t.d.paint, ink = t.ink()
            // The upper.
            var up: CGPath
            switch cover {
            case "open": up = curve("M -14 0 C -14.8 -4 -14.4 -7.4 -13.2 -11 C -11 -10.8 -9 -4.6 -3 -4 C 1 -3.6 3.4 -5 5 -6.6 C 10 -6.6 14.8 -4.2 15.4 0 Z")
            case "backless": up = curve("M -3.6 0 C -4.2 -5.6 -2 -10.6 2.6 -11 C 9 -10.6 15.2 -6.6 15.2 0 Z"); case "clog": up = curve("M -6 0 C -5.6 -4 -5 -9 -1.6 -11.4 C 2 -13 6 -10.6 9.6 -9 C 13.6 -7.2 15.6 -4 15.2 0 Z")
            case "slide": up = curve("M -2.6 0 C -2 -6.4 0.6 -10 4.6 -9.6 C 9.4 -8.8 12 -4.6 12.4 0 Z"); case "thong", "straps": up = CGMutablePath()
            default:
                if isBoot { let w: CGFloat = tall > 40 ? 2 : tall > 30 ? 0.8 : 0, k = -tall
                    up = curve("M -14 0 C -14.8 -6 -13.4 -12 -13.6 -17 C \(-14 - w) \(k * 0.62) \(-14.4 - w) \(k * 0.8) \(-14 - w) \(k) C -9 \(k - 0.9) -4 \(k - 0.9) \(0.8 + w * 0.7) \(k) C \(1.4 + w) \(k * 0.8) \(0.4 + w * 0.4) \(k * 0.6) 0 -17.4 C -0.4 -13 -0.2 -11 1.6 -9.8 C 4.6 -8 8 -7.8 10.4 -7 C 14 -5.8 15.4 -3.6 15 0 Z") }
                else if cover == "sneaker" { up = curve("M -14.4 0 C -15 -6.4 -14.4 -11.4 -13.4 -14.8 C -10 -13.4 -6.6 -13.8 -4.4 -15.4 C -1 -10.8 4 -8 9.4 -7 C 13 -6.2 15 -3.8 15 0 Z") }
                else if cover == "sporty" { up = curve("M -14 0 C -15.4 -6 -13.6 -10 -15 -15.4 C -12 -15.6 -10.6 -12.4 -7.6 -12.6 C -5.6 -12.8 -4.6 -14.4 -3.4 -16 C -0.6 -11.6 4 -8.4 9.4 -6.6 C 13.4 -5.4 15.6 -3.2 15.4 0 Z") }
                else { up = curve("M -14 0 C -14.8 -5.4 -14.4 -9.4 -13.2 -12.8 C -10 -11.8 -7 -12 -4.6 -12.8 C -1.4 -9.4 4 -7.2 9.4 -6.4 C 13.4 -5.6 15.2 -3.4 15 0 Z") }
            }
            if toe == "square", !up.isEmpty { up = up.union(curve("M 8 -6.6 L 14 -5.6 C 15.4 -5.2 15.6 -4 15.6 0 L 8 0 Z")) }
            let hole = curve("M 9.6 -9 C 11 -4.6 11.4 -3 11 1 L 24 1 L 24 -9 Z")
            if toe == "open", ["closed", "sneaker", "sporty", "open", "backless", "clog"].contains(cover) { up = up.subtracting(hole) }
            let clip = on(up)
            // What is seen inside, and the footbed.
            if ["open", "backless", "clog", "slide", "thong", "straps"].contains(cover) || toe == "open" {
                if cover == "open" { let p = c("M -13.4 -10 C -8 -9 -6 -5.6 5 -6.4 L 4 -2 L -12 -3 Z"); t.fill(p, t.d.paint(.lining).color, .lining); t.line(p, t.ink(.lining), .lining, alpha: 0.6) }
                let bed = c("M -14.4 0 C -14 -1.8 -8 -2.2 0 -1.4 C 6 -0.8 13 -1.4 15.6 0 Z"), q = t.d.paints["lining"]?.color ?? (["straps", "thong", "slide"].contains(cover) ? t.d.paint(.sole).color.mixed(with: Tint(hex: 0x6B4630), 0.24) : t.d.paint(.lining).color); t.fill(bed, q, .lining); t.line(bed, Pen.ink(for: q), .lining)
            }
            if t.d.has(.pullon) { let x: CGFloat = isBoot ? (tall > 40 ? -16 : -14.2) : -13.4, y = isBoot ? -tall : -13; t.cord(c("M \(x + 0.6) \(y + 2.4) C \(x - 2.6) \(y) \(x - 2) \(y - 3.6) \(x + 1.8) \(y - 0.4)"), .body, width: 1.1) }
            if t.d.has(.tongue) || (fasten == "laces" && !isBoot) { t.cloth(c(isBoot ? "M -3 \(-tall + 1) L 0.6 \(-tall - 4) C 2.6 \(-tall - 4) 3 \(-tall - 2) 2 \(-tall + 2) Z" : cover == "closed" ? "M -5 -12 C -4 -14.6 -2.6 -15 -1.6 -14.5 C -0.4 -13.6 0.4 -11.4 1 -9.4 Z" : "M -4.6 -14.8 C -4 -18 -2 -18.6 -0.9 -17.8 C 0.4 -16.6 1 -13.4 1.4 -10.4 Z"), .body, folds: false) }
            if t.d.has(.furlined) { let y = -tall, p = isBoot ? curve("M -14.8 \(y + 1.6) C -9 \(y + 0.6) -4 \(y + 0.6) 1.6 \(y + 1.6) L 1.8 \(y - 1.8) C -4 \(y - 2.8) -9 \(y - 2.8) -14.8 \(y - 1.8) Z") : ["backless", "clog", "slide"].contains(cover) ? curve("M -5 -1 C -5 -6 -3 -11 2 -12.4 L 3.4 -9.4 C -0.6 -8.4 -2 -5 -2 -1 Z") : curve("M -14.6 -14 L -4 -14.6 L -3 -11.6 L -13.6 -10.8 Z"); var q = t.d.paints["lining"] ?? Paint(Tint(hex: 0xF3EAD8)); q.fabric = .fur
                if !up.isEmpty { t.cloth(clip, .body) }; t.cloth(on(p), .lining, folds: false, paint: q) }
            else if !up.isEmpty { t.cloth(clip, .body) }

            // Seams and the parts with a color of their own.
            if !up.isEmpty {
                let cap = c("M 8.4 -9 C 6.4 -5 6.6 -2 7.4 1 L 26 1 L 26 -9 Z"), wing = c("M 1 -4 C 3 -4.4 5 -5 6.8 -8.6 L 26 -9 L 26 1 L -3 1 C -2.6 -1.6 -1 -3.6 1 -4 Z"), back = c("M -8.4 1 C -7.6 -4 -9.6 -7 -10.4 -\(isBoot ? 14 : 12) L -20 -\(isBoot ? 14 : 16) L -20 1 Z")
                let hasCap = t.d.has(.toecap) || t.d.has(.wingtip) || t.d.paints["toe"] != nil || cover == "sneaker" && fasten == "laces"
                if hasCap { let s = t.d.has(.wingtip) ? wing : cap; if t.d.paints["toe"] != nil || cover == "sneaker" && t.d.has(.toecap) { t.overlay2(s.intersection(clip), .toe) } else { t.line(s, ink, .toe, clip: clip) }
                    if cover == "sneaker", !t.d.has(.toecap), t.d.paints["toe"] == nil { t.fill(s, main.color.mixed(with: Self.light, 0.18), .toe, clip: clip) } }
                if t.d.has(.brogue) { let m = CGMutablePath(); for i in 0..<7 { m.addPath(dot(7.6 - 0.02 * CGFloat(i), -7.4 + CGFloat(i) * 1.1, 0.34)) }; for i in 0..<5 { let a = CGFloat(i) * 72 * .pi / 180; m.addPath(dot(11.4 + cos(a) * 1.1, -3.6 + sin(a) * 1.1, 0.3)) }; m.addPath(dot(11.4, -3.6, 0.34)); t.fill(on(m), ink, .toe, clip: clip) }
                if !["backless", "clog", "slide", "open"].contains(cover) || t.d.paints["counter"] != nil && cover == "open" { if t.d.paints["counter"] != nil { t.overlay2(back.intersection(clip), .counter) } else if fasten != "elastic" || !isBoot { t.line(back, ink, .counter, alpha: 0.75, clip: clip) } }
                if cover == "clog" { t.line(c("M -4.8 -2 C 2 -3.4 9 -3 15 -1.8"), ink, .body, alpha: 0.7, clip: clip) }
                if t.d.has(.stripe) { let s = c("M -5.6 0 L -2 -9.6 M -1.8 0 L 1.4 -8.2"); t.line(s, t.d.paint(.trim).color, .trim, width: 1.5, clip: clip) }
                if t.d.has(.stitches) { let p = c(isBoot ? "M -12 -20 C -8 \(-tall * 0.8) -4 \(-tall * 0.8) -1 -20 M -11 -18 C -8 \(-tall * 0.66) -5 \(-tall * 0.66) -2 -18 M 4 -6 C 7 -8.6 10 -6 13 -4.6 M 4 -4 C 7 -6.4 10 -4 13 -2.8" : "M 3 -7 C 6 -4 9 -3 14 -3.6 M -13 -4 C -9 -5 -5 -3.6 -1 -4.6"); t.line(p, main.color.mixed(with: Tint(hex: 0xF3E6D0), 0.6), .body, clip: clip) }
                if t.d.has(.studs) { let m = CGMutablePath(); for i in 0..<5 { m.addPath(dot(-4 + CGFloat(i) * 4.2, -1.8 - (i == 0 ? 0.2 : 0), 0.7)) }; let q = on(m); t.fill(q, t.d.paint(.metal).color, .metal); t.line(q, t.ink(.metal), .metal, alpha: 0.7) }
                if isBoot, fasten != "laces", !t.d.has(.furlined) { t.line(c("M -18 \(-tall + 2.4) C -9 \(-tall + 1.4) -4 \(-tall + 1.4) 5 \(-tall + 2.4)"), ink, .body, alpha: 0.6, clip: clip) }
            }
            // Straps of sandals.
            func strap(_ s: String, _ w: CGFloat = 2.6) { var k = t.d.paint(.straps); if t.d.paints["straps"] == nil { k = t.d.paint }; let p = c(s).copy(strokingWithWidth: w, lineCap: .butt, lineJoin: .round, miterLimit: 4); t.cloth(p, t.d.paints["straps"] == nil && ["thong", "straps"].contains(cover) ? .body : .straps, folds: false, paint: k) }
            let slim = ["thin", "high"].contains(heel)
            if cover == "thong" { strap("M 9.4 -0.6 C 7.4 -5 1 -8 -5.6 -0.6", 2); strap("M 9.4 -0.6 C 6 -8.6 2 -8.6 -1.6 -7.4", 1.7) }
            if cover == "straps" { strap("M 5.4 -0.4 C 6 -6 11.4 -6.4 12.8 -0.4", slim ? 1.8 : 3); strap("M -1.6 -0.4 C 0 -8 4.4 -8.6 6 -3", slim ? 1.6 : 2.8); if fasten != "none" { strap("M -13 -1 C -13.8 -7 -13.4 -11 -12.6 -13.4", slim ? 1.6 : 2.6) } }

            // How it's held.
            let rope = t.d.paint(.laces).color, gold = t.d.paint(.metal).color, goldInk = t.ink(.metal)
            func buckle(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat = 1) { let p = on(box(x - 1.3 * s, y - 1.5 * s, 2.6 * s, 3 * s, 0.6)); t.line(p, goldInk, .metal, width: 1.3); t.line(p, gold, .metal, width: 0.7) }
            switch fasten {
            case "laces":
                let m = CGMutablePath(), low: [(CGFloat, CGFloat)] = cover == "closed" ? [(-1.6, -10.4), (0.8, -8.9), (3.2, -7.9)] : [(-1.8, -11.6), (1, -9.2), (4, -7.8)]
                let points = isBoot ? [(3.6, -7.8), (1, -9.6)] + stride(from: 12.8, to: min(tall, 48) - 1, by: 3.4).map { (CGFloat(0) + ($0 > 34 ? 0.9 : 0), -$0) } : low
                for (x, y) in points { m.addPath(curve(isBoot && y < -11 ? "M \(x + 0.2) \(y) L \(x - 4) \(y + 1)" : "M \(x) \(y) L \(x - 3) \(y + 2.5)")) }
                if isBoot { let y = points.last!.1; t.line(c("M -4.4 \(y) C -4.4 -14 -4 -9.6 1 -6.6"), ink, .body, alpha: 0.8, clip: clip) }
                let p = on(m); t.line(p, Pen.ink(for: rope), .laces, width: 1.7); t.line(p, rope, .laces, width: 1)
            case "strap": strap(cover == "open" ? "M -7.4 -4.6 C -6.4 -11 -2 -12.8 1 -10.8 C 2.4 -9.6 2.6 -7 2.4 -4.6" : "M -5.4 -4 C -4 -10 0 -11 3 -9.6", 2); buckle(cover == "open" ? -6.6 : -4, cover == "open" ? -7 : -7)
            case "twostraps": for x in [-1, 3.6] as [CGFloat] { strap("M \(x - 4.6) -3 C \(x - 3.4) -9 \(x - 1.4) -11.4 \(x + 1.6) -10.4", 2); buckle(x - 3.7, -6) }
            case "velcro": for (x, y) in [(-3.4, -9.4), (0.6, -6.6)] as [(CGFloat, CGFloat)] { t.cloth(c("M \(x - 2.6) \(y + 3.6) L \(x + 2.6) \(y - 1.8) L \(x + 5) \(y + 0.4) L \(x - 0.4) \(y + 5.6) Z"), .straps, folds: false) }
            case "ankle": strap("M -13 -13.6 C -9.4 -11.8 -4.4 -11.8 -1.4 -13.8 C -2.4 -16 -10.6 -16.6 -13 -13.6 Z", 1.6); if cover == "open" { strap("M -13 -9 L -13 -14", 1.6) }; buckle(-6.4, -12.2, 0.8)
            case "tstrap": strap("M -7.4 -4.6 C -6.4 -11 -2 -12.8 1 -10.8 C 2.4 -9.6 2.6 -7 2.4 -4.6", 1.8); strap("M -1.6 -11.6 C 1 -10.6 4 -8.6 7 -6", 1.8); buckle(-6.6, -7)
            case "buckle": if cover == "straps" { strap("M -12.8 -12 C -8 -13 -3.6 -10.6 -0.6 -6.6", 2.6); buckle(-7, -11.8) } else { let y: CGFloat = isBoot ? -14.4 : -7; strap(isBoot ? "M -15 \(y + 1) C -9 \(y + 2.4) -4 \(y + 2) 1.6 \(y - 1)" : "M -5.4 -4 C -4 -10 0 -11 3 -9.6", 2.4); buckle(isBoot ? -4 : -3.8, isBoot ? y + 2 : -7) }
            case "zip": let p = c(isBoot ? "M -6 \(-tall + 1) C -6.4 -16 -6.8 -8 -6.4 -1.6" : "M -3 -11 C -2 -7 0 -5 3 -4"); t.line(p, ink, .metal, width: 1.4, clip: clip); t.line(p, gold, .metal, width: 0.6, clip: clip)
            case "elastic": let p = c(isBoot ? "M -10 \(-tall) L -3.6 \(-tall) C -3.6 -15 -4 -11.6 -3.2 -8 L -8.6 -8 C -9 -12.6 -9.6 -15 -10 \(-tall) Z" : "M -4.6 -16 L -1 -10.6 L -3 -7.4 C -5.4 -8.6 -6.6 -11 -7 -14 Z"); let q = t.d.paint(.lining).color; t.fill(p, q, .laces, clip: clip); t.line(p, ink, .laces, clip: clip); t.line(c(isBoot ? "M -8.2 \(-tall + 1) L -7.2 -9 M -5.6 \(-tall + 1) L -5 -9" : "M -5.6 -13.6 L -2.8 -9.6"), Pen.ink(for: q), .laces, width: 0.4, alpha: 0.7, clip: clip)
            case "tassel": strap("M -3.8 -3.4 C -2.8 -8.6 0 -10.4 3.4 -8.8 C 5 -8 5.4 -6 5 -3.4", 2); let q = c("M 2.4 -9.4 L 1 -4.6 M 3 -9.4 L 2.6 -4.2 M 3.6 -9.4 L 4.2 -4.6"); t.line(q, ink, .straps, width: 1.4); t.line(q, t.d.paint(.straps).color, .straps, width: 0.8)
            case "bow": let at = on(dot(cover == "open" ? 5.4 : 2.6, cover == "open" ? -7 : -8.8, 0.1)).boundingBox; t.bow(CGPoint(x: at.midX, y: at.midY), 2.2, .laces, tails: false, paint: t.d.paints["laces"] ?? t.d.paint)
            default: break
            }

            // The sole and the heel.
            let s = t.d.paint(.sole), sink = Pen.ink(for: s.color), h = t.d.paint(.heel)
            func edge(_ y: CGFloat) -> String { "M -14.8 \(y) C -12 \(y) -10 \(y) -8 \(y) C -3 \(y) 0 \(y) 5 \(y) C 9 \(y) 13 \(y) 15.8 \(y)" }
            func slab(_ a: CGFloat, _ b: CGFloat) -> CGPath { on(curve("\(edge(a)) C 16.8 \(a + 0.4) 16.6 \(b - 0.2) 14.8 \(b) C 11 \(b) 8 \(b) 5 \(b) C 0 \(b) -3 \(b) -8 \(b) C -10 \(b) -12 \(b) -14 \(b) C -16 \(b - 0.2) -16 \(a + 0.4) -14.8 \(a) Z")) }
            let heelPath: CGPath? = switch heel {
            case "low" where sole != "chunky": curve("M -14.6 \(10 - rise - 0.4) L -5 \(10 - rise + 0.5) L -5.4 10 L -14.2 10 Z")
            case "block": curve("M -14.8 \(10 - rise - 0.2) C -11 \(10 - rise) -8 \(10 - rise + 0.6) -5.6 \(10 - rise + 1.6) L -6.4 10 L -14 10 Z")
            case "high": curve("M -14.8 \(10 - rise - 0.2) C -11 \(10 - rise) -8.4 \(10 - rise + 0.8) -6 \(10 - rise + 2.2) C -8 \(10 - rise + 4) -8.8 8 -9 10 L -13.2 10 C -13.4 7 -14 5 -14.8 \(10 - rise - 0.2) Z")
            case "thin": curve("M -14.8 \(10 - rise - 0.2) C -11 \(10 - rise) -8.4 \(10 - rise + 0.8) -6 \(10 - rise + 2.6) C -9.6 \(10 - rise + 4) -10.8 6 -11 10 L -12.4 10 C -12.6 6 -13.8 4 -14.8 \(10 - rise - 0.2) Z")
            case "wedge": on(curve("\(edge(thick - 0.4)) L 15.8 \(thick)")).union(CGMutablePath()).isEmpty ? nil : curve("M -14.8 \(10 - rise - 0.4) C -9 \(10 - rise) -3 \(10 - rise * 0.5) 5.4 9.6 L 5.4 10 L -14.2 10 Z")
            default: nil
            }
            if let p = heelPath { t.cloth(p, .heel, folds: false, paint: heel == "wedge" && t.d.paints["heel"] == nil ? s : h); if heel == "wedge", sole == "rope" { let m = CGMutablePath(); for y in stride(from: 10 - rise + 1.4, to: 10, by: 1.5) { m.addPath(curve("M -16 \(y) L 6 \(y)")) }; t.line(m, sink, .heel, alpha: 0.7, clip: p) } }
            let p = slab(-0.4, thick); t.cloth(p, .sole, folds: false, paint: s)
            switch sole {
            case "rubber": t.line(on(curve(edge(thick * 0.5))), t.d.paint.color.lightness > 80 ? sink : t.d.paint.color.mixed(with: ink, 0.2), .sole, width: 0.6, clip: p)
            case "chunky": t.line(on(curve("M -16 \(thick * 0.6) C -10 \(thick * 0.2) -6 \(thick * 0.9) 0 \(thick * 0.55) C 6 \(thick * 0.2) 10 \(thick * 0.6) 17 \(thick * 0.3)")), sink, .sole, alpha: 0.8, clip: p); let m = CGMutablePath(); for x in stride(from: -12.6, to: 14, by: 3.4) { m.addPath(curve("M \(x) \(thick) L \(x + 0.6) \(thick - 1.3)")) }; t.line(on(m), sink, .sole, alpha: 0.7, clip: p)
            case "lug": let m = CGMutablePath(); for x in stride(from: -13, to: 14.6, by: 3.1) { m.addPath(curve("M \(x) \(thick + 0.2) L \(x) \(thick - 1.5) L \(x + 1.2) \(thick - 1.5) L \(x + 1.2) \(thick + 0.2) Z")) }; t.fill(on(m), sink, .sole, clip: p); t.line(on(curve(edge(thick - 2.6))), sink, .sole, alpha: 0.7, clip: p)
            case "rope": let m = CGMutablePath(); for x in stride(from: -15, to: 16, by: 1.5) { m.addPath(curve("M \(x) \(thick) L \(x + 1.2) -0.4")) }; t.line(on(m), sink, .sole, alpha: 0.7, clip: p)
            case "cork": let m = CGMutablePath(); for i in 0..<16 { m.addPath(dot(-13.6 + CGFloat(i) * 1.8, 0.6 + Self.chance(i, 2) * (thick - 1.2), 0.26)) }; t.fill(on(m), sink, .sole, clip: p)
            default: break
            }
        }
    }
    /// A colored part whose shape is already cut to size.
    mutating func overlay2(_ p: CGPath, _ part: Part) { cloth(p, part, folds: false) }
}
