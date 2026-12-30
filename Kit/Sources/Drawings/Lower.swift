import CoreGraphics
import Model

extension Pen {
    /// One leg on the right, from the waist to its hem.
    private func leg(waist w: CGFloat, hip: CGFloat, crotch: CGFloat, length l: CGFloat, fit: Fit) -> String {
        let (inner, outer): (CGFloat, CGFloat) = switch fit { case .slim: (6.6, 17.4); case .wide: (2.6, 31); case .flared: (4.6, 27); default: (4.4, 23) }
        let knee = crotch + (l - crotch) * 0.45
        let out = switch fit {
        case .flared: "C \(hip + 1) \(crotch) 20 \(knee - 12) 20 \(knee) C 20.4 \(knee + 14) \(outer - 2) \(l - 14) \(outer) \(l)"
        case .slim: "C \(hip + 0.6) \(crotch) 20.4 \(knee) \(outer) \(l)"
        case .wide: "C \(hip + 3) \(crotch) \(outer - 1) \(knee) \(outer) \(l)"
        default: "C \(hip + 1) \(crotch) 23.4 \(knee) \(outer) \(l)"
        }
        let back = fit == .flared ? "C 6.4 \(l - 14) 8 \(knee + 14) 7.6 \(knee) C 6 \(knee - 14) 2 \(crotch + 8) 0 \(crotch)" : "C \(inner - 0.6) \(knee) 1.4 \(crotch + 8) 0 \(crotch)"
        return "M 0 0 L \(w) 0 C \(w + 1.6) 5 \(hip) 12 \(hip) 18 \(out) L \(inner) \(l + 0.8) \(back)"
    }

    mutating func lower(_ k: Kind, _ cut: Cut, from y: CGFloat = 0) {
        let l = cut.length ?? .long
        switch k {
        case .jeans, .trousers, .joggers, .leggings:
            let fit: Fit = k == .leggings ? .slim : k == .joggers ? .straight : cut.fit ?? .straight
            let length: CGFloat = l == .regular ? 82 : 100, w: CGFloat = k == .leggings ? 16.5 : 18.5
            let p = both(leg(waist: w, hip: k == .leggings ? 20.6 : 23, crotch: 27, length: length, fit: fit))
            fill(curve("M \(-w) 0 C -8 -1.6 8 -1.6 \(w) 0 L \(w) 2 L \(-w) 2 Z"), inside)
            cloth(p); shade(p.moved(0, 0), amount: 0.04)
            if k == .leggings { line("M \(-w) 5 C -8 6.6 8 6.6 \(w) 5", alpha: 0.8, clip: p); return }
            let band = "M \(-w - 1) 4.6 C -8 6 8 6 \(w + 1) 4.6"
            line(band, clip: p)
            if k == .joggers {
                let r = CGMutablePath(); for x in stride(from: -w + 2, to: w, by: 2.6) { r.addPath(curve("M \(x) 1.2 L \(x) 4.4")) }; line(r, width: 0.55, alpha: 0.5, clip: p)
                line("M -2 5.4 C -3 9 -2.4 12 -3.4 15 M 2 5.4 C 2.6 9 2 13 3 16.6", main.mixed(with: Tint(hex: 0xF8F5EE), 0.75), width: 1.2)
                line("M -24 \(length - 7) L -3 \(length - 6) M 24 \(length - 7) L 3 \(length - 6)", clip: p); line("M \(w - 5) 6 C \(w - 4) 11 \(w) 14 \(w + 3) 16 M \(-w + 5) 6 C \(-w + 4) 11 \(-w) 14 \(-w - 3) 16", alpha: 0.85, clip: p); return
            }
            let thread = k == .jeans ? main.mixed(with: Tint(hex: 0xE0A048), 0.62) : ink
            line("M 0 5.4 L 0 25 C 0 25 3.4 24 3.8 19 L 3.8 5.8", thread, width: k == .jeans ? 0.7 : 0.75, alpha: 0.9, clip: p); fill(dot(0, 2.7, 1.1), k == .jeans ? .named("gold") : ink)
            if k == .jeans {
                line("M 8 5.8 C 9 12 14 14.6 24 14.8 M -8 5.8 C -9 12 -14 14.6 -24 14.8 M 9.4 5.8 C 10.4 10.6 15 13 24 13.2 M -9.4 5.8 C -10.4 10.6 -15 13 -24 13.2", thread, width: 0.6, alpha: 0.95, clip: p)
                line("M -40 \(length - 2.6) L 40 \(length - 2.6)", thread, width: 0.6, alpha: 0.9, clip: p)
                let loops = CGMutablePath(); for x in [-14, -6, 6, 14] as [CGFloat] { loops.addPath(box(x - 0.8, -0.6, 1.6, 6.4, 0.6)) }; fill(loops); line(loops, width: 0.55)
            } else {
                line("M 12.6 6 L 17.6 19 M -12.6 6 L -17.6 19", alpha: 0.85, clip: p)
                let hem: CGFloat = fit == .slim ? 12 : fit == .wide ? 17 : fit == .flared ? 16 : 13.8; line("M 10.6 10 C 12 40 \(hem - 1) 70 \(hem) \(length) M -10.6 10 C -12 40 \(-hem + 1) 70 \(-hem) \(length)", width: 0.6, alpha: 0.6, clip: p)
            }
        case .shorts:
            let len: CGFloat = l == .regular ? 52 : 40, p = both("M 0 0 L 18.5 0 C 20 5 23 12 24 18 L 27 \(len) L 3.4 \(len + 1.4) C 2.4 \(len - 6) 1 30 0 27")
            fill(curve("M -18.5 0 C -8 -1.6 8 -1.6 18.5 0 L 18 2 L -18 2 Z"), inside); cloth(p)
            line("M -20 4.8 C -8 6.2 8 6.2 20 4.8 M -30 \(len - 3) L 0 \(len - 1.8) L 30 \(len - 3)", alpha: 0.85, clip: p)
            line("M 0 5.6 L 0 25 M 11 6 C 12 12 17 15 24 16 M -11 6 C -12 12 -17 15 -24 16", alpha: 0.85, clip: p); fill(dot(0, 2.8, 1), ink)
        case .skirt:
            let len: CGFloat = switch l { case .short: 40; case .long: 76; case .full: 98; default: 58 }
            skirt(waist: 16.5, at: 0, length: len, fit: cut.fit ?? .flared, band: true)
        default: break
        }
    }

    /// A skirt from a waist down. Dresses use it too.
    @discardableResult
    mutating func skirt(waist w: CGFloat, at y: CGFloat, length: CGFloat, fit: Fit, band: Bool) -> CGPath {
        let end = y + length, p: CGPath
        switch fit {
        case .straight, .slim: p = both("M 0 \(y) L \(w) \(y) C \(w + 3) \(y + 7) \(w + 6) \(y + 14) \(w + 5.6) \(y + 22) L \(w + 4) \(end) C 12 \(end + 1) 6 \(end + 1.2) 0 \(end + 1.2)")
        default:
            let h = w + min(length * 0.34, 26)
            if fit == .pleated {
                // A hem that goes in and out, one pleat at a time.
                var hem = "", n = 5; let step = h / CGFloat(n); while n > 0 { let x = step * CGFloat(n); hem += " L \(x - step * 0.55) \(end + 2.2) L \(x - step) \(end)"; n -= 1 }
                p = both("M 0 \(y) L \(w) \(y) C \(w + 2.4) \(y + 10) \(h - 3) \(end - 18) \(h) \(end)\(hem)")
            } else { p = both("M 0 \(y) L \(w) \(y) C \(w + 3) \(y + 12) \(h - 4) \(end - 16) \(h) \(end) C \(h * 0.72) \(end + 4) \(h * 0.5) \(end + 0.4) \(h * 0.34) \(end + 2.4) C \(h * 0.2) \(end + 4) \(h * 0.1) \(end + 3) 0 \(end + 2.4)") }
        }
        if band { fill(curve("M \(-w) \(y) C -8 \(y - 1.6) 8 \(y - 1.6) \(w) \(y) L \(w) \(y + 2) L \(-w) \(y + 2) Z"), inside) }
        cloth(p)
        let h = p.boundingBox.maxX
        switch fit {
        case .pleated: let r = CGMutablePath(); for n in -4...4 { let t = CGFloat(n) / 5; r.addPath(curve("M \(w * t) \(y + (band ? 5 : 1)) C \(w * t * 1.1) \(y + length * 0.4) \(h * t) \(end - length * 0.3) \(h * t) \(end)")) }; line(r, alpha: 0.7, clip: p)
        case .straight, .slim: line("M 0 \(end - min(16, length * 0.3)) L 0 \(end + 2)", alpha: 0.8, clip: p)
        default: line("M \(h * 0.3) \(end + 1) C \(h * 0.28) \(end - length * 0.25) \(w * 0.55) \(y + length * 0.5) \(w * 0.45) \(y + length * 0.34) M \(-h * 0.42) \(end + 1) C \(-h * 0.4) \(end - length * 0.25) \(-w * 0.8) \(y + length * 0.42) \(-w * 0.66) \(y + length * 0.24)", alpha: 0.6, clip: p)
        }
        if band { line("M \(-w - 1) \(y + 4.4) C -8 \(y + 5.8) 8 \(y + 5.8) \(w + 1) \(y + 4.4)", clip: p) }
        return p
    }

    mutating func whole(_ k: Kind, _ cut: Cut) {
        var u = Upper(shoulder: 19.5, chest: 22.5, hem: 18.4, length: 41, neck: 8.4, sleeve: cut.sleeve ?? .short); let neck = cut.neck ?? .crew
        if k == .dress {
            let len: CGFloat = switch cut.length ?? .regular { case .short: 43; case .long: 78; case .full: 98; default: 60 }
            if cut.fit == .straight {
                // In one piece from the shoulder down.
                u.hem = 25; u.length = 41 + len; u.waist = (41, 20.6); upper(u, neck: neck)
            } else { u.waist = nil; let b = upper(u, neck: neck, ribbed: 0); _ = b; skirt(waist: 18.4, at: 40.4, length: len, fit: cut.fit ?? .flared, band: false); line("M -18.2 41 C -8 42.4 8 42.4 18.2 41", width: 1.5) }
        } else {
            u.length = 43; upper(u, neck: neck)
            let end: CGFloat = cut.length == .regular ? 118 : 136, wide = cut.fit == .wide
            let p = both("M 0 42 L 18.4 42 C 20 50 23 56 23.4 64 C \(wide ? 27 : 23.6) 80 \(wide ? 30 : 22) 110 \(wide ? 31 : 21.6) \(end) L \(wide ? 3 : 4.6) \(end + 0.8) C 4 110 1.4 84 0 73")
            cloth(p); line("M -18.4 42.6 C -8 44.4 8 44.4 18.4 42.6", width: 2.6); line("M -4 44.6 C -7 48 -6 53 -8 57 M -3.4 44.6 C -2.6 49 -4 53 -3 59", width: 1.5); line("M 12 48 L 18 60 M -12 48 L -18 60", alpha: 0.8, clip: p); line("M 0 46 L 0 72", alpha: 0.7, clip: p)
        }
    }
}
