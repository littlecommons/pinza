import CoreGraphics
import Model

/// Everything that has shoulders: its measures in centimeters, from the middle to one side.
struct Upper {
    var shoulder: CGFloat = 21, chest: CGFloat = 25, hem: CGFloat = 25, length: CGFloat = 66, neck: CGFloat = 8.5
    var sleeve = Sleeve.short
    /// How much room there is in the sleeves.
    var room: CGFloat = 0
    /// Round at the bottom, like a shirt.
    var tail: CGFloat = 0
    /// Narrower here, for dresses.
    var waist: (y: CGFloat, half: CGFloat)?

    /// The right sleeve, laid out from the shoulder.
    var arm: CGPath? {
        let s = shoulder, c = chest, r = room
        switch sleeve {
        case .none: return nil
        case .short: return curve("M \(s) 4.6 C \(s + 5) 7 \(s + 10 + r) 14 \(s + 13.5 + r) 21.5 L \(s + 5) 26.8 C \(c + 1) 24.6 \(c) 23 \(c - 0.6) 21 C \(c - 3.6) 15 \(s - 1.6) 9 \(s) 4.6 Z")
        case .elbow: return curve("M \(s) 4.6 C \(s + 6) 8 \(s + 13 + r) 22 \(s + 16.5 + r) 36.5 L \(s + 7.6) 39.6 C \(s + 6.4) 32 \(c + 1.4) 26 \(c - 0.6) 21 C \(c - 3.6) 15 \(s - 1.6) 9 \(s) 4.6 Z")
        case .long: return curve("M \(s) 4.6 C \(s + 7) 8 \(s + 12 + r) 26 \(s + 15.5 + r) 60 L \(s + 8.4) 61.2 C \(s + 7.6) 46 \(c + 3) 30 \(c - 0.6) 21 C \(c - 3.6) 15 \(s - 1.6) 9 \(s) 4.6 Z")
        }
    }
    /// The end of the right sleeve, where a cuff goes.
    func cuff(_ d: CGFloat) -> CGPath? {
        let s = shoulder, r = room
        switch sleeve {
        case .none: return nil
        case .short: return curve("M \(s + 13.5 + r - d * 0.5) \(21.5 - d) L \(s + 13.5 + r) 21.5 L \(s + 5) 26.8 L \(s + 5 - d * 0.6) \(26.8 - d) Z")
        case .elbow: return curve("M \(s + 16.5 + r - d * 0.26) \(36.5 - d) L \(s + 16.5 + r) 36.5 L \(s + 7.6) 39.6 L \(s + 7.4 - d * 0.1) \(39.6 - d) Z")
        case .long: return curve("M \(s + 15.5 + r - d * 0.09) \(60 - d) L \(s + 15.5 + r) 60 L \(s + 8.4) 61.2 L \(s + 8.4 - d * 0.08) \(61.2 - d) Z")
        }
    }

    /// The body with a neckline cut into it. `top` starts in the middle and ends at the shoulder point (neck, 0).
    func body(_ top: String) -> CGPath {
        let c = chest, l = length
        let side = sleeve == .none
            ? "L \(shoulder - 3.4) 3 C \(shoulder - 5.6) 11 \(c - 4.4) 18 \(c) 20.6"
            : "L \(shoulder) 4.6 C \(shoulder - 1.6) 9 \(c - 3.6) 15 \(c - 0.6) 21"
        let down = waist.map { w in "C \(c - 0.5) \(w.y * 0.72) \(w.half) \(w.y * 0.86) \(w.half) \(w.y) L \(hem) \(l)" } ?? "C \(c + 0.3) \(l * 0.5) \(hem) \(l * 0.75) \(hem) \(l - tail)"
        let bottom = tail > 0 ? "C \(hem - 4) \(l - tail * 0.2) \(hem - 9) \(l) \(hem - 13) \(l) L 0 \(l)" : "C \(hem * 0.6) \(l + 1.1) \(hem * 0.3) \(l + 1.1) 0 \(l + 1.1)"
        return both(top + " " + side + " " + down + " " + bottom)
    }
}

/// How far a neckline goes down, and what is seen behind it.
func neckline(_ n: Neck, _ w: CGFloat) -> (cut: String, width: CGFloat, edge: String?) {
    switch n {
    case .crew: ("M 0 7.6 C \(w * 0.62) 7.6 \(w * 0.95) 4 \(w) 0", w, "M 0 10 C \(w * 0.75) 10 \(w * 1.22) 5.4 \(w + 2.2) 0.6")
    case .v: ("M 0 17 L \(w) 0", w, "M 0 19.6 L \(w + 2) 0.6")
    case .scoop: ("M 0 14.4 C \(w * 0.8) 14.4 \(w * 1.12) 8 \(w + 2) 0.4", w + 2, "M 0 16.4 C \(w * 0.95) 16.4 \(w * 1.36) 9 \(w + 3.8) 0.8")
    case .square: ("M 0 12.6 L \(w + 0.6) 12.6 L \(w + 1.6) 0.4", w + 1.6, nil)
    case .high, .straps: ("M 0 0 L \(w) 0", w, nil)
    }
}

extension Pen {
    /// Sleeves, body, neck and hems. Returns the body, for what goes on top of it.
    @discardableResult
    mutating func upper(_ u: Upper, neck: Neck, ribbed: CGFloat = 0, trim: Tint? = nil) -> CGPath {
        if neck == .straps { return strapped(u) }
        let n = neckline(neck, u.neck)
        // The back of the inside, seen through the neck.
        if neck != .high { fill(curve("M \(-n.width) 0 C \(-n.width * 0.6) 3 \(n.width * 0.6) 3 \(n.width) 0 L \(n.width) 1 L 0 19 L \(-n.width) 1 Z"), inside, clip: both(n.cut + " L \(n.width) -1 L 0 -1")) ; line("M \(-n.width) 0 C \(-n.width * 0.6) 3 \(n.width * 0.6) 3 \(n.width) 0") }
        if let a = u.arm { cloth(a, folds: false, turn: u.sleeve == .long ? -4 : 0); cloth(a.flipped, folds: false, turn: u.sleeve == .long ? 4 : 0); shade(a, amount: 0.07) }
        let body = u.body(n.cut)
        cloth(body)
        if neck == .high { let c = curve("M \(-u.neck) 0.6 C \(-u.neck + 1) -3 \(-u.neck + 1.4) -5 \(-u.neck + 1.2) -8.6 C -3 -10 3 -10 \(u.neck - 1.2) -8.6 C \(u.neck - 1.4) -5 \(u.neck - 1) -3 \(u.neck) 0.6 C 4 3.4 -4 3.4 \(-u.neck) 0.6 Z"); cloth(c, folds: false); line("M \(-u.neck + 1.3) -4.6 C -3 -3 3 -3 \(u.neck - 1.3) -4.6", alpha: 0.6) }
        if let edge = n.edge {
            if let trim { fill(both(n.edge! + " L \(n.width) 0 " + back(n.cut)), trim, clip: body) }
            line(curve(edge) + curve(edge).flipped, alpha: 0.7, clip: body)
        }
        if ribbed > 0 { ribs(u, ribbed, body, trim) } else { hems(u, body) }
        return body
    }
    /// Along the neckline back to the middle, to close the band around a neck.
    private func back(_ cut: String) -> String { cut.replacingOccurrences(of: "M", with: "L").components(separatedBy: " C ").first! }

    /// A line of stitches along the bottom and the sleeves.
    mutating func hems(_ u: Upper, _ body: CGPath) {
        if u.tail == 0 { line("M \(-u.hem) \(u.length - 2.4) C \(-u.hem * 0.5) \(u.length - 1.4) \(u.hem * 0.5) \(u.length - 1.4) \(u.hem) \(u.length - 2.4)", width: 0.55, alpha: 0.55, clip: body) }
        if let c = u.cuff(2.2) { line(c + c.flipped, width: 0.55, alpha: 0.55) }
    }
    mutating func ribs(_ u: Upper, _ d: CGFloat, _ body: CGPath, _ trim: Tint? = nil) {
        let l = u.length
        let band = curve("M \(-u.hem - 1) \(l - d) C \(-u.hem * 0.5) \(l - d + 1) \(u.hem * 0.5) \(l - d + 1) \(u.hem + 1) \(l - d) L \(u.hem + 1) \(l + 3) L \(-u.hem - 1) \(l + 3) Z")
        if let trim { fill(band, trim, clip: body) }
        line("M \(-u.hem) \(l - d) C \(-u.hem * 0.5) \(l - d + 1) \(u.hem * 0.5) \(l - d + 1) \(u.hem) \(l - d)", clip: body)
        let r = CGMutablePath(); for x in stride(from: -u.hem + 2.4, to: u.hem - 1, by: 3) { r.addPath(curve("M \(x) \(l - d + 1.8) L \(x) \(l - 0.4)")) }
        line(r, width: 0.55, alpha: 0.5, clip: body)
        if let c = u.cuff(d * 0.9) { if let trim { fill(c + c.flipped, trim) }; line(c + c.flipped) }
    }
    /// Thin straps instead of shoulders.
    private mutating func strapped(_ u: Upper) -> CGPath {
        let w = u.neck + 1.5, c = u.chest - 1
        line("M \(-w) 14 C \(-w + 0.6) 8 \(-w + 1) 3 \(-w + 2.4) 0 M \(w) 14 C \(w - 0.6) 8 \(w - 1) 3 \(w - 2.4) 0", ink, width: 2.6)
        line("M \(-w) 14 C \(-w + 0.6) 8 \(-w + 1) 3 \(-w + 2.4) 0 M \(w) 14 C \(w - 0.6) 8 \(w - 1) 3 \(w - 2.4) 0", main, width: 1.3)
        fill(curve("M \(-w) 14 C -4 12 4 12 \(w) 14 L 0 18 Z"), inside)
        let down = u.waist.map { w in "C \(c) \(w.y * 0.72) \(w.half) \(w.y * 0.86) \(w.half) \(w.y) L \(u.hem) \(u.length)" } ?? "C \(c) \(u.length * 0.5) \(u.hem) \(u.length * 0.75) \(u.hem) \(u.length)"
        let body = both("M 0 17 C 4 17 \(w - 3) 15.4 \(w) 13.4 C \(w + 3) 14 \(c - 4) 19 \(c) 21 \(down) C \(u.hem * 0.6) \(u.length + 1.1) \(u.hem * 0.3) \(u.length + 1.1) 0 \(u.length + 1.1)")
        cloth(body); hems(Upper(hem: u.hem, length: u.length, sleeve: .none), body)
        return body
    }

    /// Two wings and the band behind them.
    mutating func collar(_ w: CGFloat, size: CGFloat = 8) {
        let wing = curve("M 0 7.4 L \(size * 0.72) \(size + 5.4) L \(w + 3.6) 3.6 C \(w + 2) 0 \(w + 0.4) -2 \(w - 1) -2.6 C \(w - 2) 1.6 4 5.4 0 7.4 Z")
        fill(curve("M \(-w + 1) -2.6 C -3 -0.6 3 -0.6 \(w - 1) -2.6 C \(w - 2) 1.6 4 5.4 0 7.4 C -4 5.4 \(-w + 2) 1.6 \(-w + 1) -2.6 Z"), inside); line("M \(-w + 1) -2.6 C -3 -0.6 3 -0.6 \(w - 1) -2.6")
        cloth(wing, folds: false); cloth(wing.flipped, folds: false)
    }
    mutating func buttons(from a: CGFloat, to b: CGFloat, count: Int, x: CGFloat = 0, r: CGFloat = 0.95) {
        for n in 0..<count { let y = a + (b - a) * CGFloat(n) / CGFloat(max(count - 1, 1)); fill(dot(x, y, r), ink); fill(dot(x, y, r * 0.45), main.mixed(with: ink, 0.4)) }
    }
    mutating func zip(from a: CGFloat, to b: CGFloat) { line("M 0 \(a) L 0 \(b)", width: 1.7); line("M 0 \(a) L 0 \(b)", main.mixed(with: Tint(hex: 0xEFE3C8), 0.6), width: 0.55); fill(box(-0.9, a + 1, 1.8, 4, 0.9), Self.ink(for: main)) }
    mutating func pocket(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) { line("M \(x - w / 2) \(y) L \(x + w / 2) \(y) L \(x + w / 2) \(y + h * 0.8) L \(x) \(y + h) L \(x - w / 2) \(y + h * 0.8) Z", alpha: 0.85) }
    /// A hood lying on the shoulders.
    mutating func hood(_ w: CGFloat) {
        let h = both("M 0 -8 C \(w * 0.7) -8.4 \(w + 4.6) -4.4 \(w + 4.4) 1.8 C \(w + 3.6) 7 5 9.6 0 14")
        cloth(h, folds: false); let hole = both("M 0 -4.2 C \(w * 0.5) -4.4 \(w) -2 \(w - 0.4) 1.4 C \(w - 1.4) 5 4 6.4 0 10"); fill(hole, inside); line(hole)
    }
}

extension Pen {
    mutating func top(_ k: Kind, _ cut: Cut) {
        let l = cut.length ?? .regular, dl: CGFloat = l == .short ? -15 : l == .long ? 10 : 0
        switch k {
        case .tshirt:
            let u = Upper(length: 66 + dl, sleeve: cut.sleeve ?? .short); let b = upper(u, neck: cut.neck ?? .crew)
            if cut.front == .pocket { fill(curve("M 7 19 L 16 19 L 16 27.6 L 11.5 30 L 7 27.6 Z"), main.mixed(with: ink, 0.12), clip: b); pocket(11.5, 19, 9, 11) }
        case .top: upper(Upper(shoulder: 20, chest: 22, hem: 22, length: 58 + dl, neck: 8.5, sleeve: .none), neck: cut.neck ?? .scoop)
        case .polo:
            let b = upper(Upper(length: 67 + dl, sleeve: cut.sleeve ?? .short), neck: .crew); let placket = curve("M -2 6 L 2 6 L 2 23 L -2 23 Z"); fill(placket, main.mixed(with: ink, 0.12), clip: b); line(placket, alpha: 0.8); buttons(from: 12, to: 20, count: 2); collar(8.5, size: 6.6)
        case .shirt:
            let u = Upper(chest: 26, hem: 26, length: 72 + dl, sleeve: cut.sleeve ?? .long, tail: 6), b = upper(u, neck: .crew)
            line("M -1.9 8 L -1.9 \(u.length) M 1.9 8 L 1.9 \(u.length)", width: 0.6, alpha: 0.6, clip: b); buttons(from: 15, to: u.length - 9, count: l == .short ? 4 : 6); if let c = u.cuff(5) { line(c + c.flipped) }
            if cut.front == .pocket { pocket(12, 20, 9.6, 11.4) }; collar(8.8)
        case .knitwear: upper(Upper(shoulder: 23, chest: 27, hem: 25.5, length: 64 + dl, neck: 9, sleeve: cut.sleeve ?? .long, room: 2), neck: cut.neck ?? .crew, ribbed: 5.6)
        case .sweatshirt:
            let u = Upper(shoulder: 23, chest: 28, hem: 26, length: 66 + dl, neck: 9, sleeve: cut.sleeve ?? .long, room: 2.6), b = upper(u, neck: .crew, ribbed: 6)
            if cut.front == .hood || cut.front == .zip {
                let y = u.length - 24; let p = curve("M -12 \(y) L 12 \(y) L 16.4 \(y + 12) L 16.4 \(y + 17.6) L -16.4 \(y + 17.6) L -16.4 \(y + 12) Z"); fill(p, main.mixed(with: ink, 0.08), clip: b); line(p, alpha: 0.85, clip: b)
                if cut.front == .zip { zip(from: 9, to: u.length) }
                hood(9); line("M -3 11.4 C -3.6 16 -3.2 19 -3.8 22 M 3 11.4 C 3.6 16 3 20 3.6 24", main.mixed(with: Tint(hex: 0xF8F5EE), 0.7), width: 1.2)
            } else { line("M -3.4 9.6 L 0 14.4 L 3.4 9.6", alpha: 0.7, clip: b) }
        default: break
        }
    }

    /// What goes over the rest. It hangs closed, with whatever it closes with.
    mutating func layer(_ k: Kind, _ cut: Cut) {
        let l = cut.length ?? .regular
        switch k {
        case .cardigan:
            let u = Upper(shoulder: 22.5, chest: 26.5, hem: 26, length: l == .short ? 50 : l == .long ? 84 : 66, sleeve: .long, room: 2), b = upper(u, neck: .v, ribbed: 5)
            line("M -1.9 17.4 L -1.9 \(u.length + 1) M 1.9 17.4 L 1.9 \(u.length + 1)", alpha: 0.8, clip: b); if cut.front != .plain { buttons(from: 23, to: u.length - 4, count: 5, r: 1.2) }
        case .vest:
            let u = Upper(shoulder: 22, chest: 25.5, hem: 25, length: 63, neck: 8.5, sleeve: .none), b = upper(u, neck: .high)
            if cut.front == .zip { for y in stride(from: 9.0, to: 62, by: 9) { line("M -27 \(y) C -14 \(y + 1.8) 14 \(y + 1.8) 27 \(y)", alpha: 0.7, clip: b) }; zip(from: -7, to: 63) } else { line("M 0 1 L 0 64", clip: b); buttons(from: 6, to: 56, count: 5); pocket(12.5, 38, 11, 12); pocket(-12.5, 38, 11, 12) }
        case .blazer:
            let u = Upper(shoulder: 23, chest: 26, hem: 26.5, length: 74, sleeve: .long, room: 1.6), b = upper(u, neck: .v); let deep: CGFloat = cut.front == .double ? 33 : 38
            fill(curve("M -8.5 0 L 0 \(deep) L 8.5 0 C 4 2.6 -4 2.6 -8.5 0 Z"), inside); line("M 0 \(deep) C 0.4 50 1 66 5 75", clip: b)
            let lapel = curve("M 8.5 -0.6 L 14.6 11.4 L 11.4 14 L 14.4 17 L 0 \(deep) L 6.4 5 Z"); cloth(lapel, folds: false); cloth(lapel.flipped, folds: false); line("M 8.5 0 C 4 2.6 -4 2.6 -8.5 0", width: 2.4)
            if cut.front == .double { for x in [-6.4, 6.4] as [CGFloat] { buttons(from: 38, to: 49, count: 2, x: x, r: 1.3) } } else { buttons(from: 41, to: 51, count: 2, r: 1.3) }
            line("M 9 52 L 20 51 M -9 52 L -20 51", width: 1.6); line("M 10 25 L 17 24", width: 1.2)
        case .jacket:
            let u = Upper(shoulder: 23, chest: 27, hem: 25.5, length: l == .short ? 52 : l == .long ? 74 : 62, sleeve: .long, room: 2.4), b = upper(u, neck: cut.front == .hood ? .crew : .crew, ribbed: 5.4)
            if cut.front == .buttons {
                line("M -27 19 L 27 19 M -14 25 L -11 \(u.length - 5) M 14 25 L 11 \(u.length - 5)", clip: b); for x in [-13.4, 13.4] as [CGFloat] { let f = curve("M \(x - 6) 19 L \(x + 6) 19 L \(x + 6) 23 L \(x) 26 L \(x - 6) 23 Z"); fill(f, main.mixed(with: ink, 0.14)); line(f); fill(dot(x, 23.6, 0.8), Tint.named("gold")) }
                line("M -1.9 8 L -1.9 \(u.length) M 1.9 8 L 1.9 \(u.length)", alpha: 0.75, clip: b); buttons(from: 14, to: u.length - 3, count: 5, r: 1.1); collar(9)
            } else {
                line("M 11 \(u.length - 22) L 17 \(u.length - 11) M -11 \(u.length - 22) L -17 \(u.length - 11)", width: 1.3); zip(from: cut.front == .hood ? 10 : 4, to: u.length)
                if cut.front == .hood { hood(9) } else { let c = curve("M -10 -1 C -4 2.4 4 2.4 10 -1 L 10.8 4 C 7 9 3 10 0 10 C -3 10 -7 9 -10.8 4 Z"); cloth(c, folds: false); line("M 0 2 L 0 10") }
            }
        case .raincoat:
            let u = Upper(shoulder: 23, chest: 28, hem: l == .full ? 34 : 31, length: l == .regular ? 78 : l == .full ? 118 : 96, sleeve: .long, room: 3), b = upper(u, neck: .crew)
            line("M 3.4 10 L 3.4 \(u.length + 1)", clip: b); for y in stride(from: 18, to: u.length - 14, by: 16) { fill(dot(0, y, 1.2), Tint(hex: 0xEFE3C8)); line(dot(0, y, 1.2)) }
            for x in [-15.5, 15.5] as [CGFloat] { let f = box(x - 7, u.length * 0.55, 14, 5, 1.4); fill(f, main.mixed(with: ink, 0.12)); line(f) }; hood(9.4)
        case .coat:
            let u = Upper(shoulder: 23.5, chest: 28, hem: l == .full ? 35 : 32, length: l == .regular ? 84 : l == .full ? 126 : 106, sleeve: .long, room: 3), b = upper(u, neck: .v)
            let deep: CGFloat = 30, x: CGFloat = cut.front == .double ? 7 : 4; fill(curve("M -8.5 0 L 0 \(deep) L 8.5 0 C 4 2.6 -4 2.6 -8.5 0 Z"), inside)
            line("M \(x) \(deep - 8) L \(x) \(u.length + 1)", clip: b)
            if cut.front == .hood { line("M \(x) 10 L \(x) \(deep)", clip: b); hood(9.6); for y in [28, 44, 60] as [CGFloat] { line("M -6 \(y) L 6 \(y)", Tint(hex: 0xEFE3C8), width: 0.9); fill(box(-2.4, y - 1, 4.8, 2, 1), Tint(hex: 0x6B4630)) } } else {
                let lapel = curve("M 8.6 -1.6 C 13 2 16 7 17.6 12.6 L 12.6 14.4 L 16 19 L 0 \(deep + 3) L 5.6 6 Z"); cloth(lapel, folds: false); cloth(lapel.flipped, folds: false); line("M 8.5 -0.4 C 4 2.6 -4 2.6 -8.5 -0.4", width: 2.6)
                if cut.front == .double { for x in [-7, 7] as [CGFloat] { buttons(from: 40, to: 66, count: 3, x: x - (x > 0 ? 3 : 0), r: 1.5) } } else { buttons(from: 38, to: 68, count: 3, r: 1.5) }
            }
            line("M 13 \(u.length * 0.54) L 21 \(u.length * 0.68) M -13 \(u.length * 0.54) L -21 \(u.length * 0.68)", width: 1.7)
        default: break
        }
    }
}
