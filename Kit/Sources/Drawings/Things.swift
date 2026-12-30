import CoreGraphics
import Model

// What stands on a shelf: shoes from the side, one behind the other, and small things.
extension Pen {
    static let sole = Tint(hex: 0xF3EAD8), leather = Tint(hex: 0x8A5A38), metal = Tint(hex: 0xCDB26C)

    /// The same shape twice, the far one a little darker, because shoes come in pairs.
    private mutating func pair(_ dx: CGFloat, _ dy: CGFloat, _ draw: (inout Pen) -> Void) {
        var one = Pen(main: main, second: second, pattern: pattern); one.fine = fine; draw(&one)
        var t = CGAffineTransform(translationX: dx, y: dy)
        func moved(_ p: CGPath) -> CGPath { p.copy(using: &t)! }
        let shade = Tint(hex: 0x2A1420)
        layers += one.layers.map { Layer(path: moved($0.path), tint: $0.tint.mixed(with: shade, 0.16), alpha: $0.alpha, line: $0.line, clip: $0.clip.map(moved)) }
        layers += one.layers
    }

    mutating func shoes(_ k: Kind, _ cut: Cut) {
        switch k {
        case .sneakers:
            pair(5, -4.4) { p in
                let up = curve("M -14.4 6.4 C -15 0 -14.4 -5 -13.4 -8.4 C -10 -7 -6.6 -7.4 -4.4 -9 C -1 -4.4 4 -1.6 9.4 -0.6 C 13 0.2 15 2.6 15 6.4 Z")
                p.cloth(up); if p.pattern == .plain { p.fill(curve("M 8.4 -0.8 C 13 0 15.4 2.6 15.2 6.6 L 7 6.6 C 6 3 6.6 1 8.4 -0.8 Z"), p.main.mixed(with: Pen.sole, 0.5), clip: up) }
                p.line("M -14 -2 C -10 -1 -8 1.4 -7.4 6.4 M 8.4 -0.8 C 6.4 1.2 6 3.4 6.8 6.4", alpha: 0.75, clip: up)
                p.line("M -1.6 -5 L -4.6 -2.6 M 1.4 -2.8 L -1.8 -0.2 M 4.6 -1.2 L 1.6 1.6", Pen.sole, width: 1.5); p.line("M -1.6 -5 L -4.6 -2.6 M 1.4 -2.8 L -1.8 -0.2 M 4.6 -1.2 L 1.6 1.6", p.ink, width: 0.4, alpha: 0.6)
                let s = curve("M -15.2 5.4 L 15.4 5.4 C 16.6 6 16.6 9.4 14.6 9.6 L -14.4 9.6 C -16.2 9.4 -16.2 6 -15.2 5.4 Z"); p.fill(s, Pen.sole); p.line(s, Pen.ink(for: Pen.sole)); p.line("M -15 7.6 L 15.6 7.6", p.main.mixed(with: p.ink, 0.2), width: 0.8)
            }
        case .shoes:
            pair(5, -4) { p in
                let up = curve("M -14 6.4 C -14.8 1 -14.4 -3 -13.2 -6.4 C -10 -5.4 -7 -5.6 -4.6 -6.4 C -1.4 -3 4 -0.8 9.4 0 C 13.4 0.8 15.2 3 15 6.4 Z")
                p.cloth(up); p.line("M -7.4 -5.6 C -6.6 -1 -4 1 0.4 1.4 C 2.8 1.2 3.2 -0.4 2.4 -2 M 5.4 -0.8 C 4.4 2 4.8 4.6 6 6.4", alpha: 0.85, clip: up)
                p.line("M -1.8 -3.6 L -4 -1.6 M 0.6 -2.4 L -1.6 -0.2", width: 1)
                let s = curve("M -14.4 6.2 L 15.4 6.2 L 15 8 L -5.6 8 L -6 10 L -14.4 10 Z"); p.fill(s, Tint(hex: 0x3A2A22)); p.line(s, Tint(hex: 0x3A2A22))
            }
        case .heels:
            pair(5.4, -3.6) { p in
                let up = curve("M -12.6 -4.6 C -9 -5.4 -7 -4 -4 -0.6 C 0 3.6 6 4.4 10 4.8 C 13 5.2 15.4 7 15.4 9 L 4 9.2 C -1 9 -4 5 -7 1.6 C -8.6 3 -9.6 6 -9.8 9.6 L -11.4 9.6 C -12 4 -13.6 0 -12.6 -4.6 Z")
                p.cloth(up); p.line("M -12 -3.6 C -8.4 -3 -5.6 -0.4 -2.6 2.6 C 1 5.4 5 6 9 5.4", width: 0.6, alpha: 0.6, clip: up)
            }
        case .boots:
            let h: CGFloat = cut.length == .long ? 38 : cut.length == .regular ? 25 : 14
            pair(6.4, -3.4) { p in
                let up = curve("M -13.6 6.4 C -14.4 0 -13.6 -8 -14 \(-h) C -9 \(-h - 1) -4 \(-h - 1) 0.4 \(-h) C 0 -10 -0.6 -5 1.4 -3.4 C 4.6 -1.6 8 -1.4 10.4 -0.6 C 14 0.6 15.4 3 15 6.4 Z")
                p.cloth(up); p.line("M -14 \(-h + 3) C -9 \(-h + 2) -4 \(-h + 2) 0.4 \(-h + 3)", alpha: 0.8, clip: up)
                if h < 20 { let e = curve("M -9.6 \(-h) L -4 \(-h) C -4 -8 -4.4 -5 -3.6 -1.6 L -8.6 -1.6 C -9 -6 -9.4 -8 -9.6 \(-h) Z"); p.fill(e, p.inside); p.line(e, width: 0.6) } else { p.line("M -6 \(-h + 3) C -6.4 -14 -7 -6 -6.6 6", width: 0.6, alpha: 0.6, clip: up) }
                let s = curve("M -14.2 6 L 15.4 6 L 15.2 8.4 L -5 8.4 L -5.4 10.4 L -14.2 10.4 Z"); p.fill(s, Tint(hex: 0x3A2A22)); p.line(s, Tint(hex: 0x3A2A22))
            }
        case .sandals:
            pair(5.4, -4.6) { p in
                let s = curve("M -14.6 5.4 C -8 3.4 -2 5.6 4 6 C 9 6.4 13 5.4 15.6 5.6 C 16.4 7 16 8.8 14.6 9.2 L -14 9.2 C -15.6 8.6 -15.8 6.4 -14.6 5.4 Z"); p.fill(s, Tint(hex: 0xC9A77A)); p.line(s, Pen.ink(for: Tint(hex: 0xC9A77A)))
                for t in ["M 5 6.2 C 6 0.4 11 0 14 5.6 L 10.6 6 C 9.6 3.6 8.6 3.6 8.2 6.2 Z", "M -13.4 5 C -13.6 0 -13.4 -4 -12.6 -7 L -9.8 -6.4 C -10.4 -3 -10.4 1 -10 4.2 Z", "M -12.4 -5.4 C -8 -5.6 -3 -4.4 0.4 -1.4 L 1.6 5.8 L -1.4 5.4 L -2 0.4 C -5 -2 -8 -2.6 -12 -2.4 Z"] { p.cloth(curve(t), folds: false) }
                p.fill(dot(-8, -4, 0.9), Pen.metal)
            }
        case .slippers:
            pair(5.4, -4.6) { p in
                let s = curve("M -14.6 6 L 15 6 C 16 7 15.8 9.4 14.4 9.6 L -14 9.6 C -15.6 9.2 -15.8 7 -14.6 6 Z")
                p.fill(curve("M -14 6.2 C -13 4 -8 3.6 -2 4.6 L 0 6.2 Z"), p.inside)
                p.cloth(curve("M -3.4 6.2 C -4 1 -2 -4 2.6 -4.4 C 9 -4 15 0 15 6.2 Z")); p.line("M -3.2 3 C -2.6 -1 -0.6 -2.4 2.8 -2.6", p.main.mixed(with: Pen.sole, 0.7), width: 2.2); p.fill(s, Pen.sole); p.line(s, Pen.ink(for: Pen.sole))
            }
        default: break
        }
    }

    mutating func thing(_ k: Kind, _ cut: Cut) {
        switch k {
        case .hat:
            let brim = curve("M -19 5 C -12 -0.6 12 -0.6 19 5 C 21 8 12 10.6 0 10.6 C -12 10.6 -21 8 -19 5 Z"); cloth(brim, folds: false)
            let crown = curve("M -10.4 5.6 C -11 -4 -9.6 -10.4 -6 -11 C -3 -11.4 -1.6 -9.4 0 -9.4 C 1.6 -9.4 3 -11.4 6 -11 C 9.6 -10.4 11 -4 10.4 5.6 C 5 8 -5 8 -10.4 5.6 Z"); cloth(crown)
            let band = curve("M -10.7 0.4 C -5 3 5 3 10.7 0.4 L 10.4 5.6 C 5 8 -5 8 -10.4 5.6 Z"); fill(band, second.distance(to: main) < 18 ? ink : second, clip: crown); line(band)
        case .cap:
            let visor = curve("M 6 5 C 12 2.6 19 4 22 8.4 C 17 10.4 10 9.6 5 8.8 Z"); cloth(visor, pattern == .blocks ? second : nil, folds: false)
            let dome = curve("M -12.4 7.6 C -13.4 -3 -8 -9 0 -9 C 8 -9 12 -2 11.6 6 C 5 9 -5 9.4 -12.4 7.6 Z"); cloth(dome, patterned: pattern != .blocks); line("M 0 -9 C 3 -4 4 2 3.6 8 M 0 -9 C -5 -5 -7 1 -6.6 8.6", alpha: 0.75, clip: dome); fill(dot(0, -9.2, 1.2), ink)
        case .beanie:
            let dome = curve("M -11.6 5 C -12 -6 -7.4 -12.6 0 -12.6 C 7.4 -12.6 12 -6 11.6 5 Z"); cloth(dome)
            let cuff = curve("M -12.6 2.4 C -5 4.4 5 4.4 12.6 2.4 L 12.4 10 C 5 12 -5 12 -12.4 10 Z"); cloth(cuff, folds: false, patterned: false)
            let r = CGMutablePath(); for x in stride(from: -9.6, through: 9.6, by: 2.4) { r.addPath(curve("M \(x) 5 L \(x) 10")) }; line(r, width: 0.6, alpha: 0.6, clip: cuff); fill(dot(0, -14, 3.2)); line(dot(0, -14, 3.2))
        case .scarf:
            let back = curve("M -9 -13 C -4 -17.6 4 -17.6 9 -13 C 11 -9 10 -4 7 0 L -7 0 C -10 -4 -11 -9 -9 -13 Z"); cloth(back, folds: false); let hole = curve("M -4.6 -10.6 C -2 -13 2 -13 4.6 -10.6 C 5 -8 3 -5 0 -2.6 C -3 -5 -5 -8 -4.6 -10.6 Z"); fill(hole, inside); line(hole)
            for (t, end) in [("M -1 -4 C 3 -1 6 6 6.6 22 L -2.4 22.6 C -2.6 12 -4 4 -7 -1 Z", (-2.4, 6.6, 22.4)), ("M 2 -5 C -2 0 -6 8 -10 17 L -2 20.4 C 2 12 6 4 8 -1.6 Z", (-10, -2, 18.8))] as [(String, (CGFloat, CGFloat, CGFloat))] {
                let f = CGMutablePath(); for n in 0..<5 { let x = end.0 + 0.8 + (end.1 - end.0 - 1.6) * CGFloat(n) / 4; f.addPath(curve("M \(x) \(end.2 - 1) L \(x - (end.0 < -5 ? 1.4 : -0.1)) \(end.2 + 3.6)")) }
                line(f, main.mixed(with: ink, 0.25), width: 1); cloth(curve(t)) }
        case .gloves:
            pair(9.5, 0.6) { p in
                let g = curve("M -5 12 L -5.2 3 C -8 1 -9.6 -2 -10 -4.6 C -9.4 -6.4 -7.4 -6 -6.6 -4 L -5 -1 L -5 -10 C -4.6 -11.8 -2.8 -11.8 -2.6 -10 L -2.2 -3 L -1.8 -12.4 C -1.4 -14 0.4 -14 0.6 -12.4 L 0.8 -3 L 1.8 -11.4 C 2.4 -13 4 -12.8 4 -11 L 3.6 -2.4 L 5 -8 C 5.8 -9.4 7.2 -8.8 7 -7.2 C 6.6 -2 6 2 5 4 L 5 12 Z")
                p.cloth(g); p.line("M -6 6.4 C -2 7.4 2 7.4 6 6.4", clip: g)
            }
        case .belt:
            let ring = CGMutablePath(); ring.addPath(dot(0, 0, 11)); line(ring, ink, width: 5.6); line(ring, main, width: 4.2); line(dot(0, 0, 7.2), ink, width: 3.6); line(dot(0, 0, 7.2), main.mixed(with: inside, 0.3), width: 2.4)
            let end = curve("M 6 8.6 L 19 8.6 C 20.6 9.6 20.6 12.2 19 13 L 0 13 Z"); cloth(end, folds: false, patterned: false); fill(dot(12, 10.8, 0.6) + dot(15, 10.8, 0.6) + dot(18, 10.8, 0.6), ink); let b = box(1.4, 7, 7, 7.6, 1.6); line(b, Self.ink(for: Self.metal), width: 2.6); line(b, Self.metal, width: 1.5); line("M 2 10.8 L 9 10.8", Self.ink(for: Self.metal), width: 1)
        case .bag:
            line("M -8 -6 C -8 -21 8 -21 8 -6", ink, width: 3); line("M -8 -6 C -8 -21 8 -21 8 -6", main.mixed(with: ink, 0.25), width: 1.7)
            let b = curve("M -14.6 -7 L 14.6 -7 C 15.6 0 16.8 8 17.2 13.6 C 17.2 15.4 16 16 14.6 16 L -14.6 16 C -16 16 -17.2 15.4 -17.2 13.6 C -16.8 8 -15.6 0 -14.6 -7 Z"); cloth(b)
            let flap = curve("M -14.6 -7 L 14.6 -7 C 15 -3 14 3 0 5.6 C -14 3 -15 -3 -14.6 -7 Z"); if pattern == .plain { fill(flap, main.mixed(with: ink, 0.12)) }; line(flap); fill(box(-1.8, 2.8, 3.6, 5, 1), Self.metal); line(box(-1.8, 2.8, 3.6, 5, 1), Self.ink(for: Self.metal), width: 0.6)
        case .backpack:
            line("M -4 -14 C -4 -18.6 4 -18.6 4 -14", width: 2.4); line("M -12 -4 C -17 2 -17 10 -13 15 M 12 -4 C 17 2 17 10 13 15", width: 2.6)
            let b = curve("M -13 16 C -14.4 6 -14 -4 -11 -10 C -8 -15.4 8 -15.4 11 -10 C 14 -4 14.4 6 13 16 C 9 17.6 -9 17.6 -13 16 Z"); cloth(b); let p = box(-9.4, 2, 18.8, 11.4, 3); fill(p, main.mixed(with: ink, 0.13)); line(p); line("M -9.4 5.6 L 9.4 5.6 M -10.6 -5 C -5 -3.4 5 -3.4 10.6 -5", alpha: 0.85); fill(box(6, 4.4, 1.6, 4.4, 0.8), Self.metal)
        case .tie:
            let b = curve("M -2.4 -20 L 2.4 -20 C 3 -8 5 8 5 15 L 0 21 L -5 15 C -5 8 -3 -8 -2.4 -20 Z"); cloth(b); let knot = curve("M -4 -25.4 L 4 -25.4 L 2.6 -19.4 L -2.6 -19.4 Z"); cloth(knot, folds: false)
        case .glasses:
            line("M -15 -1 C -17 -4 -14 -7 -11 -7 M 15 -1 C 17 -4 14 -7 11 -7", main, width: 1.8)
            for x in [-8, 8] as [CGFloat] { let g = curve("M \(x - 6.6) -2.6 C \(x - 6) -4.6 \(x + 6) -4.6 \(x + 6.6) -2.6 C \(x + 7) 3 \(x + 3.4) 6 \(x) 6 C \(x - 3.4) 6 \(x - 7) 3 \(x - 6.6) -2.6 Z"); fill(g, main.mixed(with: Tint(hex: 0x9FB4B0), 0.7), alpha: 0.7); line(g, main, width: 2) }
            line("M -1.6 -1.6 C -0.6 -2.8 0.6 -2.8 1.6 -1.6", main, width: 1.8)
        case .jewelry:
            line("M -11 -13 C -12 2 -6 9 0 9.6 C 6 9 12 2 11 -13", ink, width: 1.5); line("M -11 -13 C -12 2 -6 9 0 9.6 C 6 9 12 2 11 -13", main, width: 0.8)
            let gem = curve("M 0 9 C 4.6 12.6 4.8 17.4 0 19.6 C -4.8 17.4 -4.6 12.6 0 9 Z"); fill(gem, second.distance(to: main) < 18 ? .named("teal") : second); line(gem); for (x, y) in [(-7.6, 4), (7.6, 4), (-10.4, -3), (10.4, -3)] as [(CGFloat, CGFloat)] { fill(dot(x, y, 1.5)); line(dot(x, y, 1.5), width: 0.5) }
        case .watch:
            let s = curve("M -4 -17 L 4 -17 L 4.8 -7 L -4.8 -7 Z M -4.8 7 L 4.8 7 L 4 17 C 2 18.6 -2 18.6 -4 17 Z"); cloth(s, second.distance(to: main) < 18 ? Self.leather : second, folds: false); fill(dot(0, 0, 8.4)); line(dot(0, 0, 8.4)); fill(dot(0, 0, 6.2), Self.sole); line(dot(0, 0, 6.2), width: 0.6); line("M 0 -3.8 L 0 0 L 2.8 1.6", Tint(hex: 0x35201A), width: 0.9)
        case .underwear:
            let p = both("M 0 -9 L 15 -9 C 16 -5 16 -2 15.4 1 C 10 2.4 5.4 6 3.6 11.4 L 0 11.8"); cloth(p); line("M -16 -6 C -6 -4.6 6 -4.6 16 -6", clip: p); line("M -15 0 C -9 1.6 -5 5 -3 11 M 15 0 C 9 1.6 5 5 3 11", width: 0.6, alpha: 0.5, clip: p)
        case .bra:
            line("M -9 -1 C -9.6 -8 -8 -13 -6 -16 M 9 -1 C 9.6 -8 8 -13 6 -16 M -14 5 C -17 4 -19 2 -20 0 M 14 5 C 17 4 19 2 20 0", width: 2.2); line("M -9 -1 C -9.6 -8 -8 -13 -6 -16 M 9 -1 C 9.6 -8 8 -13 6 -16 M -14 5 C -17 4 -19 2 -20 0 M 14 5 C 17 4 19 2 20 0", main, width: 1.1)
            let cup = curve("M 0.6 4 C 2 0 6 -3.6 9.4 -3.4 C 13 -3 15.6 2 15 7 C 11 9.8 4 9.6 0.6 7.6 Z"); cloth(cup, folds: false); cloth(cup.flipped, folds: false); line("M 3 6 C 6 3 11 2.6 14.4 4 M -3 6 C -6 3 -11 2.6 -14.4 4", width: 0.6, alpha: 0.6)
        case .socks:
            let h: CGFloat = cut.length == .long ? 26 : cut.length == .short ? 7 : 15
            pair(7, -2) { p in
                let s = curve("M -5 \(-h) L 4.6 \(-h) C 4.4 -4 4.6 0 6 1.4 C 9 3 13 4 14.6 6.4 C 15.8 10 13 11.6 9.6 11.6 C 4 11.6 -1 11 -4.4 7.4 C -6.4 4 -5 -4 -5 \(-h) Z")
                p.cloth(s); p.line("M -6 \(-h + 3.6) L 6 \(-h + 3.6)", clip: s); p.fill(curve("M -6 3 C -2 2 0 5 -0.4 12 L -8 12 Z"), p.pattern == .plain ? p.main.mixed(with: p.ink, 0.16) : p.second, clip: s); p.fill(curve("M 11.4 2 C 9.4 6 9.8 9 11 13 L 18 13 L 18 2 Z"), p.pattern == .plain ? p.main.mixed(with: p.ink, 0.16) : p.second, clip: s)
            }
        case .tights:
            let p = both("M 0 -34 L 10 -34 C 12.6 -26 13.6 -18 12.8 -8 C 12 8 10.6 20 9.6 31 C 10.6 33 13 33.6 14.6 35 C 15 37 13 37.6 10 37.4 C 6 37.4 4.4 36 4.8 32 C 5 16 3 0 0 -15"); cloth(p); line("M -11 -30.6 C -4 -29.4 4 -29.4 11 -30.6 M 0 -30 L 0 -15", alpha: 0.7, clip: p)
        case .pajamas:
            let t = both("M 0 2 L 14 2 C 16.4 10 17.4 24 17 38 L 3.4 38.6 C 2.8 28 1.4 22 0 19"); cloth(t.moved(6.4, 0)); line("M -8 5.4 L 21 5.4", alpha: 0.7, clip: t.moved(6.4, 0))
            var o = Pen(main: main, second: second, pattern: pattern); let u = Upper(shoulder: 21, chest: 25, hem: 25, length: 62, sleeve: cut.sleeve ?? .long); let b = o.upper(u, neck: .crew); o.line("M 0 8 L 0 64", alpha: 0.7, clip: b); o.buttons(from: 15, to: 55, count: 4); o.collar(8.5, size: 7)
            var tr = CGAffineTransform(translationX: -6, y: -20).scaledBy(x: 0.62, y: 0.62); layers += o.layers.map { l in Layer(path: l.path.copy(using: &tr)!, tint: l.tint, alpha: l.alpha, line: l.line.map { $0 * 0.75 }, clip: l.clip.flatMap { $0.copy(using: &tr) }) }
        case .swimwear:
            line("M -8 -16 C -8.6 -22 -7.4 -26 -6 -28 M 8 -16 C 8.6 -22 7.4 -26 6 -28", width: 2.6); line("M -8 -16 C -8.6 -22 -7.4 -26 -6 -28 M 8 -16 C 8.6 -22 7.4 -26 6 -28", main, width: 1.4)
            let p = both("M 0 -10 C 4 -11 7 -14 8.4 -17.4 C 11 -16.6 13.4 -13 14 -9 C 13.6 -3 11.4 1 11.4 6 C 11.6 11 14.4 14 15.4 19 C 10 20 5.4 23.4 3.4 29 L 0 29.4"); cloth(p); line("M -12 4.4 C -4 6 4 6 12 4.4", width: 0.6, alpha: 0.5, clip: p)
        default:
            // Something else: folded, with a label that says nothing yet.
            for (n, w) in [(2, 16.0), (1, 15.2), (0, 15.8)] as [(Int, CGFloat)] { let y = 2 + CGFloat(n) * 5; let f = curve("M \(-w) \(y - 5) C \(-w * 0.4) \(y - 6) \(w * 0.4) \(y - 6) \(w - 1) \(y - 5) C \(w + 1.4) \(y - 4) \(w + 1.4) \(y) \(w - 1) \(y + 0.4) C \(w * 0.4) \(y + 1) \(-w * 0.4) \(y + 1) \(-w) \(y + 0.4) Z"); cloth(f, n == 1 ? main.mixed(with: Self.sole, 0.35) : nil) }
            let tag = curve("M 3 -3 L 9 -3 L 9 4 L 6 6.4 L 3 4 Z"); fill(tag, Self.sole); line(tag, Self.ink(for: Self.sole)); fill(dot(6, 4, 0.7), Self.ink(for: Self.sole))
        }
    }
}
