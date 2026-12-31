import CoreGraphics
import Foundation
import Model

extension Tailor {
    private var gold: Tint { d.paint(.metal).color }
    /// Something of metal, drawn as a line.
    mutating func wire(_ p: CGPath, _ w: CGFloat, _ part: Part = .metal, tint: Tint? = nil) { let t = tint ?? d.paint(part).color; line(p, Pen.ink(for: t), part, width: w + 0.8); line(p, t, part, width: w) }
    /// Links along a path.
    mutating func chain(_ p: CGPath, _ part: Part, _ r: CGFloat = 1, tint: Tint? = nil) { let m = CGMutablePath(); for ring in p.rings(r * 2.1) { for q in ring { m.addPath(dot(q.x, q.y, r)) } }; wire(m, 0.5, part, tint: tint) }
    /// A row of beads along a path.
    mutating func beads(_ p: CGPath, _ r: CGFloat, _ part: Part) { let m = CGMutablePath(); for ring in p.rings(r * 2.05) { for q in ring { m.addPath(dot(q.x, q.y, r)) } }; let t = d.paint(part).color; fill(m, t, part); line(m, Pen.ink(for: t), part); let s = CGMutablePath(); for ring in p.rings(r * 2.05) { for q in ring { s.addPath(dot(q.x - r * 0.3, q.y - r * 0.3, r * 0.26)) } }; fill(s, Self.light, part, alpha: 0.8) }

    // MARK: Bags

    mutating func bag() {
        let shape = d[.shape], shut = d[.shut], b: CGPath, ink = ink()
        /// Where the handles meet it, and its middle.
        var x: CGFloat = 10, top: CGFloat = -8
        switch shape {
        case "tote": b = curve("M -16 -12 L 16 -12 L 14.6 19 C 14.4 20 14 20.4 13 20.4 L -13 20.4 C -14 20.4 -14.4 20 -14.6 19 Z"); x = 7; top = -12
        case "crossbody": b = box(-11.6, -6, 23.2, 16.4, 3.4); x = 11; top = -3; case "clutch": b = box(-15.6, -6, 31.2, 17, 1.6); x = 12; top = -6
        case "bucket": b = curve("M -10 -10 C -4 -8.4 4 -8.4 10 -10 C 11.6 0 12.6 8 12 14 C 11.6 17 -11.6 17 -12 14 C -12.6 8 -11.6 0 -10 -10 Z"); x = 9.6; top = -8
        case "halfmoon": b = curve("M -16 -5 C -6 -1.4 6 -1.4 16 -5 C 18 6 10 14 0 14 C -10 14 -18 6 -16 -5 Z"); x = 15; top = -4; case "satchel": b = box(-17, -8, 34, 24, 2.4); x = 6; top = -8
        case "basket": b = curve("M -17 -8 C -6 -5.6 6 -5.6 17 -8 L 13 15 C 12.6 17 -12.6 17 -13 15 Z"); x = 8; top = -6.6; case "backpack": b = curve("M -13 17 C -14.4 7 -14 -3 -11 -9 C -8 -14.4 8 -14.4 11 -9 C 14 -3 14.4 7 13 17 C 9 18.6 -9 18.6 -13 17 Z"); x = 4; top = -13
        case "sports": b = curve("M -20 -4 C -20 -8.6 -17 -9 -14 -9 L 14 -9 C 17 -9 20 -8.6 20 -4 L 20 9 C 20 12.6 18 13.4 15 13.4 L -15 13.4 C -18 13.4 -20 12.6 -20 9 Z"); x = 7; top = -6
        case "waist": b = curve("M -13 -3.4 C -9 -6 9 -6 13 -3.4 C 14.4 3 11 8.4 6 9 C 2 9.4 -2 9.4 -6 9 C -11 8.4 -14.4 3 -13 -3.4 Z"); x = 13; top = -1
        case "purse": b = box(-10, -5.6, 20, 13, 2.2); x = 8; top = -5; case "drawstring": b = curve("M -11 -13 C -8 -10.6 -4 -12.6 0 -11 C 4 -12.6 8 -10.6 11 -13 C 14 -2 14.4 8 14 17 C 9 19 -9 19 -14 17 C -14.4 8 -14 -2 -11 -13 Z"); x = 10; top = -12
        case "suitcase": b = box(-14, -14, 28, 38, 4); x = 4; top = -14
        default: b = curve("M -14.6 -7 L 14.6 -7 C 15.6 0 16.8 8 17.2 13.6 C 17.2 15.4 16 16 14.6 16 L -14.6 16 C -16 16 -17.2 15.4 -17.2 13.6 C -16.8 8 -15.6 0 -14.6 -7 Z"); x = 11.6; top = -6
        }
        // Handles and straps go behind.
        let y = top, strap = d.paint(.straps).color
        func handle(_ p: CGPath, _ w: CGFloat = 1.8) { if d[.handle] == "chain" { chain(p, .straps, 1.05, tint: d.paints["straps"]?.color ?? gold) } else { cord(p, .straps, width: w, tint: strap) } }
        if shape == "backpack" { cord(curve("M -12 -3 C -17.4 3 -17.4 11 -13 16 M 12 -3 C 17.4 3 17.4 11 13 16"), .straps, width: 2.2) }
        if shape == "waist" { cord(curve("M -12.6 -1 C -18 -3 -19 -11 -10 -13 C -4 -14 4 -14 10 -13 C 19 -11 18 -3 12.6 -1"), .straps, width: 2) }
        if shape == "drawstring" { cord(curve("M -10 -11 C -17 -2 -17 10 -13.4 16 M 10 -11 C 17 -2 17 10 13.4 16"), .straps, width: 0.9) }
        if shape == "suitcase" { let p = curve("M -5 -14 L -5 -26 L 5 -26 L 5 -14"); wire(p, 1.2); cord(curve("M -4.4 -26 L 4.4 -26"), .straps, width: 2.2); for x in [-9.6, 9.6] as [CGFloat] { cloth(box(x - 2, 23, 4, 4.6, 1.6), .straps, folds: false, paint: Paint(Tint(hex: 0x3A3632))) } }
        else { switch d[.handle] {
        case "none": break
        case "short": handle(curve("M \(-x) \(y + 1) C \(-x) \(y - 8) \(x) \(y - 8) \(x) \(y + 1)"), 2)
        case "two": handle(curve("M \(-x + 1.4) \(y) C \(-x + 1.4) \(y - 15.6) \(x + 1.4) \(y - 15.6) \(x + 1.4) \(y)"), 1.7)
        default: if shape != "backpack" || d[.handle] == "chain" { handle(curve("M \(-x) \(y + 1) C \(-x * 0.9) \(y - 20) \(x * 0.9) \(y - 20) \(x) \(y + 1)"), 1.6) }
        } }
        if shut == "open", !["drawstring"].contains(shape) { let t = d.paint(.lining).color, p = shape == "tote" ? curve("M -16 -12 C -8 -14.4 8 -14.4 16 -12 Z") : curve("M \(-x - (shape == "basket" ? 8 : 1)) \(y - 1) C -5 \(y - 4) 5 \(y - 4) \(x + (shape == "basket" ? 8 : 1)) \(y - 1) C 5 \(y + 2) -5 \(y + 2) \(-x - (shape == "basket" ? 8 : 1)) \(y - 1) Z"); fill(p, t, .lining); line(p, Pen.ink(for: t), .lining) }
        cloth(b, .body)
        print(on: b)
        if d[.handle] == "two" { handle(curve("M \(-x) \(y + (shape == "sports" ? 16 : 6)) L \(-x) \(y) C \(-x) \(y - 14) \(x) \(y - 14) \(x) \(y) L \(x) \(y + (shape == "sports" ? 16 : 6))"), 1.8) }
        switch shape {
        case "suitcase": for x in [-8, -4, 0, 4, 8] as [CGFloat] { line(curve("M \(x) -11 L \(x) 21"), ink, .body, alpha: 0.6) }
        case "sports": line(curve("M -13 -9 C -14.6 0 -14.6 6 -13 13.4 M 13 -9 C 14.6 0 14.6 6 13 13.4"), ink, .body, clip: b)
        case "drawstring": let m = CGMutablePath(); for x in stride(from: -9.0, through: 9, by: 3) { m.addPath(curve("M \(x) -12 L \(x * 1.1) -6")) }; line(m, ink, .body, alpha: 0.6, clip: b); line(curve("M -12 -9.4 C -5 -8 5 -8 12 -9.4"), strap, .straps, width: 1, clip: b)
        case "bucket": line(curve("M -10.6 -4.6 C -4 -3 4 -3 10.6 -4.6"), strap.mixed(with: ink, 0.4), .straps, width: 1, clip: b); cord(curve("M -0.6 -3.4 C -3 1 -2 4 -3 7 M 0.6 -3.4 C 3 1 1.6 4 2.6 6"), .straps, width: 0.8)
        case "backpack": line(curve("M -10.6 -5 C -5 -3.4 5 -3.4 10.6 -5"), ink, .body, alpha: 0.85)
        case "basket": line(curve("M -17 -5 C -6 -2.6 6 -2.6 17 -5"), ink, .body, alpha: 0.8, clip: b)
        case "tote": line(curve("M -16 -9.4 L 16 -9.4"), ink, .body, alpha: 0.5, clip: b)
        default: break
        }
        if d.has(.pocket) { let p = shape == "backpack" ? box(-9.4, 3, 18.8, 11.4, 3) : box(-8.6, 3, 17.2, 9, 1.6); cloth(p, .pockets, folds: false); line(curve(shape == "backpack" ? "M -9.4 6.4 L 9.4 6.4" : "M -8.6 5.6 L 8.6 5.6"), ink, .pockets, alpha: 0.8) }
        let box0 = b.boundingBox, m = box0.midY
        switch shut {
        case "flap": let deep = box0.minY + box0.height * 0.56, l = box0.minX, r = box0.maxX, f = shape == "clutch" ? curve("M \(l) \(box0.minY) L \(r) \(box0.minY) L \(r) \(box0.minY + 2) L 1.4 \(deep + 2) C 0.6 \(deep + 2.6) -0.6 \(deep + 2.6) -1.4 \(deep + 2) L \(l) \(box0.minY + 2) Z").intersection(b) : curve("M \(l - 2) \(box0.minY - 1) L \(r + 2) \(box0.minY - 1) C \(r + 1) \(deep * 0.6) \(r * 0.86) \(deep) 0 \(deep) C \(l * 0.86) \(deep) \(l - 1) \(deep * 0.6) \(l - 2) \(box0.minY - 1) Z").intersection(b)
            cloth(f, .flap, folds: false); if d.paints["flap"] == nil, d.paint.weave == .plain { fill(f, ink, .flap, alpha: 0.1) }; let q = box(-1.8, deep - 2.8, 3.6, 5, 1); fill(q, gold, .metal); line(q, self.ink(.metal), .metal)
        case "zip": let z = shape == "suitcase" ? curve("M \(-14) 4 L 14 4") : curve("M \(box0.minX + 2) \(box0.minY + (shape == "halfmoon" ? 4.4 : 3.4)) C -6 \(box0.minY + (shape == "halfmoon" ? 6 : 3.6)) 6 \(box0.minY + (shape == "halfmoon" ? 6 : 3.6)) \(box0.maxX - 2) \(box0.minY + (shape == "halfmoon" ? 4.4 : 3.4))"); if shape != "backpack" { line(z, ink, .metal, width: 1.5, clip: b); line(z, gold, .metal, width: 0.6, clip: b) }; let q = shape == "backpack" ? box(6, 5.4, 1.6, 4.4, 0.8) : box(box0.maxX - 6.4, box0.minY + (shape == "suitcase" ? 18 : 3.6), 1.6, 4.4, 0.8); fill(q, gold, .metal); line(q, self.ink(.metal), .metal)
        case "clasp": line(curve("M \(box0.minX) \(box0.minY + 2.6) L \(box0.maxX) \(box0.minY + 2.6)"), gold, .metal, width: 1.4, clip: b); let q = dot(-1.3, box0.minY - 0.4, 1.4) + dot(1.3, box0.minY - 0.4, 1.4); fill(q, gold, .metal); line(q, self.ink(.metal), .metal)
        case "buckles": let f = curve("M \(box0.minX - 1) \(box0.minY - 1) L \(box0.maxX + 1) \(box0.minY - 1) L \(box0.maxX + 1) \(m + 1) L \(box0.minX - 1) \(m + 1) Z").intersection(b); cloth(f, .flap, folds: false); for x in [-0.5, 0.5] as [CGFloat] { let c = x * box0.width * 0.5, p = box(c - 1.5, m - 7, 3, 12, 0.8); cloth(p, .straps, folds: false, paint: Paint(strap.mixed(with: ink, 0.25), d.paint.fabric)); let q = box(c - 2.3, m - 0.4, 4.6, 3.6, 0.7); line(q, self.ink(.metal), .metal, width: 1.4); line(q, gold, .metal, width: 0.8) }
        default: break
        }
        if d.has(.piping) { line(b, d.paint(.trim).color, .trim, width: 1.4) }
        if d.has(.fringe) { fringe(curve("M \(box0.minX + 2) \(box0.maxY - 1) L \(box0.maxX - 2) \(box0.maxY - 1)"), length: 6, part: .body, step: 1.1) }
        if d.has(.tassel) { let c = CGPoint(x: box0.maxX - 5, y: box0.minY + 3); cord(curve("M \(c.x) \(c.y) L \(c.x + 1) \(c.y + 4)"), .trim, width: 0.6); fringe(curve("M \(c.x + 0.2) \(c.y + 5) L \(c.x + 2) \(c.y + 5)"), length: 5, part: .trim, step: 0.4); fill(dot(c.x + 1.1, c.y + 5, 1.2), d.paint(.trim).color, .trim); line(dot(c.x + 1.1, c.y + 5, 1.2), self.ink(.trim), .trim) }
        if d.has(.charm) { let c = CGPoint(x: box0.minX + 5.4, y: box0.minY + 4); wire(curve("M \(c.x) \(c.y - 3) L \(c.x) \(c.y + 1.6)"), 0.5); let p = Self.motif(.heart).scaled(4.6).moved(c.x, c.y + 3.6); fill(p, gold, .metal); line(p, self.ink(.metal), .metal) }
        if d.has(.studs) { let g = CGMutablePath(); for x in stride(from: box0.minX + 3, to: box0.maxX - 2, by: 3) { g.addPath(dot(x, box0.maxY - 2.4, 0.6)) }; fill(g, gold, .metal); line(g, self.ink(.metal), .metal, alpha: 0.7) }
    }

    // MARK: Hats

    mutating func hat() {
        let ink = ink(), k: CGFloat = switch d[.brim] { case "small": 0.82; case "wide": 1.24; default: 1 }
        func ribbon(_ p: String, _ clip: CGPath) { let q = curve(p).intersection(clip); cloth(q, .band, folds: false) }
        func brim(_ w: CGFloat, _ y: CGFloat, _ h: CGFloat, _ lift: CGFloat = 5.4) { let w = w * k; cloth(curve("M \(-w) \(y) C \(-w * 0.62) \(y - lift) \(w * 0.62) \(y - lift) \(w) \(y) C \(w * 1.1) \(y + h * 0.5) \(w * 0.62) \(y + h) 0 \(y + h) C \(-w * 0.62) \(y + h) \(-w * 1.1) \(y + h * 0.5) \(-w) \(y) Z"), .brim, folds: false) }
        var top = CGPoint(x: 0, y: -12.6)
        switch d[.shape] {
        case "bucket": let c = curve("M -9.6 2 L -8 -8.4 C -7.6 -10.4 7.6 -10.4 8 -8.4 L 9.6 2 C 4 4 -4 4 -9.6 2 Z"); cloth(c, .body); if d.has(.bandribbon) { ribbon("M -12 -1.6 C -4 0.6 4 0.6 12 -1.6 L 12 5 L -12 5 Z", c) }; let w = 14.4 * k; cloth(curve("M -9.6 1.6 C -4 3.6 4 3.6 9.6 1.6 L \(w) 9 C \(w * 0.5) 12.6 \(-w * 0.5) 12.6 \(-w) 9 Z"), .brim, folds: false); line(curve("M \(-w * 0.86) 6.6 C \(-w * 0.4) 9.6 \(w * 0.4) 9.6 \(w * 0.86) 6.6"), self.ink(.brim), .brim, alpha: 0.6); top.y = -10
        case "fedora", "cowboy":
            let cow = d[.shape] == "cowboy"; if cow { let w = 21 * k; cloth(curve("M \(-w) -2 C \(-w * 0.8) 4 \(-w * 0.5) 4.6 0 4.6 C \(w * 0.5) 4.6 \(w * 0.8) 4 \(w) -2 C \(w * 1.04) 5 \(w * 0.6) 11 0 11 C \(-w * 0.6) 11 \(-w * 1.04) 5 \(-w) -2 Z"), .brim, folds: false) } else { brim(19, 5, 5.6) }
            let c = curve("M -10.4 5.6 C -11 -4 -9.6 \(cow ? -12 : -10.4) -6 \(cow ? -13 : -11) C -3 \(cow ? -13.4 : -11.4) -1.6 -9.4 0 -9.4 C 1.6 -9.4 3 \(cow ? -13.4 : -11.4) 6 \(cow ? -13 : -11) C 9.6 \(cow ? -12 : -10.4) 11 -4 10.4 5.6 C 5 8 -5 8 -10.4 5.6 Z"); cloth(c, .body); if d.has(.bandribbon) { ribbon(cow ? "M -13 3 C -5 5.4 5 5.4 13 3 L 13 9 L -13 9 Z" : "M -13 0 C -5 3 5 3 13 0 L 13 9 L -13 9 Z", c) }; line(curve("M 0 -9 C 0.6 -7 0.4 -5 0 -3.6"), ink, .body, alpha: 0.6); top.y = -10
        case "sun": brim(23, 4, 8.4, 6.4); let c = curve("M -9.4 4.6 C -10 -5 -6.6 -9 0 -9 C 6.6 -9 10 -5 9.4 4.6 C 4.6 6.6 -4.6 6.6 -9.4 4.6 Z"); cloth(c, .body); if d.has(.bandribbon) { ribbon("M -12 0 C -5 2.6 5 2.6 12 0 L 12 8 L -12 8 Z", c) }; top.y = -9
        case "boater": brim(18, 5, 4.4, 3.4); let c = curve("M -10 5.6 L -10 -4.6 C -9 -6.6 9 -6.6 10 -4.6 L 10 5.6 C 5 7.4 -5 7.4 -10 5.6 Z"); cloth(c, .body); line(curve("M -10 -4 C -5 -2.4 5 -2.4 10 -4"), ink, .body, alpha: 0.6); if d.has(.bandribbon) { ribbon("M -12 0.4 C -5 2.4 5 2.4 12 0.4 L 12 8 L -12 8 Z", c) }; top.y = -6
        case "tophat": brim(15.6, 7, 4, 3.6); let c = curve("M -9 8 C -8 0 -9 -8 -10.4 -15 C -5 -17 5 -17 10.4 -15 C 9 -8 8 0 9 8 C 4 9.8 -4 9.8 -9 8 Z"); cloth(c, .body); if d.has(.bandribbon) { ribbon("M -12 2.6 C -5 4.6 5 4.6 12 2.6 L 12 12 L -12 12 Z", c) }; line(curve("M -10.4 -15 C -5 -13 5 -13 10.4 -15"), ink, .body, alpha: 0.7); top.y = -16
        case "straw": let w = 20 * k; let c = curve("M 0 -10 C 1.4 -9 \(w * 0.8) 5 \(w) 8 C \(w * 0.6) 12 \(-w * 0.6) 12 \(-w) 8 C \(-w * 0.8) 5 -1.4 -9 0 -10 Z"); cloth(c, .body); for q in [0.35, 0.6, 0.82] as [CGFloat] { line(curve("M \(-w * q) \(-10 + 18 * q) C \(-w * q * 0.6) \(-7 + 18 * q) \(w * q * 0.6) \(-7 + 18 * q) \(w * q) \(-10 + 18 * q)"), ink, .body, alpha: 0.5, clip: c) }; cord(curve("M -8 10 C -8 18 -3 21 0 21 C 3 21 8 18 8 10"), .band, width: 0.8); top.y = -10
        case "beanie", "slouchy":
            let slouch = d[.shape] == "slouchy", c = slouch ? curve("M -11.6 5 C -12.6 -5 -11 -14 -3 -15 C 4 -15.6 15 -14 16.6 -9 C 17.4 -5.6 12.6 -3 11.6 5 Z") : curve("M -11.6 5 C -12 -6 -7.4 -12.6 0 -12.6 C 7.4 -12.6 12 -6 11.6 5 Z"); cloth(c, .body); if slouch { line(curve("M 11 0 C 10 -4 12 -7 15 -8 M -2 -15 C 1 -13 2 -10 2 -7"), ink, .body, alpha: 0.6, clip: c) }
            let q = curve("M -12.6 2.4 C -5 4.4 5 4.4 12.6 2.4 L 12.4 10 C 5 12 -5 12 -12.4 10 Z"); cloth(q, .band, folds: false, paint: d.paints["band"] ?? d.paint); if d.paint.fabric != .ribbed { let m = CGMutablePath(); for x in stride(from: -9.6, through: 9.6, by: 2.4) { m.addPath(curve("M \(x) 5 L \(x) 10")) }; line(m, ink, .band, alpha: 0.5, clip: q) }; top = slouch ? CGPoint(x: 15.4, y: -9) : CGPoint(x: 0, y: -13.4)
        case "beret": cloth(curve("M -13.6 3 C -18 -2 -12 -9 -1 -9.6 C 10 -10 18.6 -5 16 1.4 C 14.6 5 -10 6.6 -13.6 3 Z"), .body); line(curve("M -11.6 4 C -4 6.4 6 6 13.6 3.4"), ink, .band, width: 1.7); line(curve("M 0 -9.6 C 0 -11 1 -11.6 1.4 -12.4"), ink, .body, width: 1.4); top.y = -11
        case "visor", "cap", "flat", "helmet":
            let s = d[.shape]
            if s == "flat" { let c = curve("M -13.6 6 C -14.6 -2 -8 -7.4 1 -7.4 C 9 -7.4 15 -3 17.6 3 C 13 5.6 -6 8.6 -13.6 6 Z"); cloth(c, .body); line(curve("M -4 -7 C -1 -3 0 2 0 7 M 6 -6.8 C 9 -3 10 0 10.4 5"), ink, .body, alpha: 0.7, clip: c); cloth(curve("M 6 5.6 C 11 4.8 15 3.6 17.6 2.4 C 20.6 3.6 21.6 6 21 7.6 C 16 7 11 7.4 6.6 8.4 Z"), .brim, folds: false); fill(dot(1.4, -7.6, 1), ink, .body); top.y = -7.6; break }
            if s == "helmet" { let c = curve("M -13 6 C -15 -5 -8 -11 1 -11 C 11 -11 17 -4 16 4 C 10 5.4 -4 7.6 -13 6 Z"); cloth(c, .body); for p in ["M -9 -2 C -4 -7 2 -8.4 8 -7.4 L 8.4 -5.6 C 2 -6 -3 -4.6 -7.6 0 Z", "M -10 3 C -4 -1 4 -2.6 12 -2 L 12.4 0 C 5 -0.4 -3 1.4 -9 4.6 Z"] { fill(curve(p), d.paint(.lining).color, .lining); line(curve(p), ink, .lining) }; cord(curve("M -7 6.6 C -5 12 -1 15 1 16 C 3 14 6 10 7 5.4"), .band, width: 1); top.y = -11; break }
            let w = 1 + (k - 1) * 0.8, v = curve("M 6 5 C \(12 * w) 2.6 \(19 * w) 4 \(22 * w) 8.4 C \(17 * w) 10.4 10 9.6 5 8.8 Z"); cloth(v, .brim, folds: false)
            if s == "visor" { let c = curve("M -12.4 1.6 C -5 3.4 5 3.4 11.8 0.6 L 11.6 6 C 5 9 -5 9.4 -12.4 7.6 Z"); let back = curve("M -12.4 1.6 C -8 -0.6 7 -1.4 11.8 0.6 L 11.6 3 C 6 1 -7 1.6 -12.2 4 Z"); fill(back, d.paint(.lining).color, .lining); line(back, ink, .lining); cloth(c, .body); top.y = 2; break }
            let dome = curve("M -12.4 7.6 C -13.4 -3 -8 -9 0 -9 C 8 -9 12 -2 11.6 6 C 5 9 -5 9.4 -12.4 7.6 Z"); cloth(dome, .body); line(curve("M 0 -9 C 3 -4 4 2 3.6 8 M 0 -9 C -5 -5 -7 1 -6.6 8.6"), ink, .body, alpha: 0.75, clip: dome); fill(dot(0, -9.2, 1.2), ink, .body); if d.has(.bandribbon) { ribbon("M -15 3.6 C -5 6 5 5.6 14 2.6 L 14 10 L -15 10 Z", dome) }; top.y = -9.4
        case "turban": let c = curve("M -12 6 C -16 -4 -9 -12.6 0 -12.6 C 9 -12.6 16 -4 12 6 C 6 9 -6 9 -12 6 Z"); cloth(c, .body); for p in ["M -12.6 4 C -8 -3 0 -7.6 9 -9", "M -13.6 0 C -9 -6 -3 -10 4 -12", "M -10 7 C -4 0 5 -4 13 -5", "M 12.6 4 C 8 1 5 -1 2.6 -3.4", "M 13.6 0 C 11 -2 9 -3.6 7 -5"] { line(curve(p), ink, .body, alpha: 0.8, clip: c) }; if d.paints["gem"] != nil || d.has(.badge) { fill(dot(0, 0, 1.8), d.paint(.gem).color, .gem); wire(dot(0, 0, 2), 0.6) }
        case "headband": let c = curve("M -12 2 C -13 -8 -7 -13 0 -13 C 7 -13 13 -8 12 2 L 9 2.4 C 9.4 -5 5 -9 0 -9 C -5 -9 -9.4 -5 -9 2.4 Z"); cloth(c, .body); if d.has(.bow) { bow(CGPoint(x: 4, y: -11), 4, .body, tails: false) }
        case "earflaps": let c = curve("M -11 0 C -12 -9 -7 -12.6 0 -12.6 C 7 -12.6 12 -9 11 0 Z"); var q = d.paint(.lining); if d.paints["lining"] == nil { q = Paint(Tint(hex: 0xE8D9BE)) }; q.fabric = .fur; for m in [1, -1] as [CGFloat] { cloth(curve("M \(m * 13.4) -1 C \(m * 14.6) 6 \(m * 13) 13 \(m * 9.6) 14.6 C \(m * 7) 13 \(m * 6.6) 5 \(m * 7) 0 Z"), .lining, folds: false, paint: q) }; cloth(c, .body); cloth(curve("M -13 2 C -5 4.6 5 4.6 13 2 L 12.4 -6 C 5 -3.6 -5 -3.6 -12.4 -6 Z"), .lining, folds: false, paint: q); cord(curve("M -9.6 14 C -9 18 -8 19 -8.4 22 M 9.6 14 C 9 18 8 19 8.4 22"), .band, width: 0.8)
        case "small": let c = curve("M -9 3.6 C -9.6 -3 -6 -6.4 0 -6.4 C 6 -6.4 9.6 -3 9 3.6 C 4 5.6 -4 5.6 -9 3.6 Z"); cloth(c, .body); line(curve("M -9.2 0.8 C -4 2.8 4 2.8 9.2 0.8"), d.paints["band"] != nil ? d.paint(.band).color : ink, .band, width: d.paints["band"] != nil ? 1.6 : nil, clip: c); top.y = -6.4
        case "hairbow": bow(.zero, 11, .body, tails: true)
        case "earmuffs": wire(curve("M -11 4 C -12 -14 12 -14 11 4"), 1.6, .band, tint: d.paints["band"]?.color ?? Tint(hex: 0x6E665C)); for x in [-11, 11] as [CGFloat] { cloth(CGPath(ellipseIn: CGRect(x: x - 5, y: -1, width: 10, height: 12), transform: nil), .body, folds: false) }
        default: break
        }
        printOnTop()
        if d.has(.pompom) { var q = d.paint(.pompom); if d.paints["pompom"] == nil { q.fabric = .fur }; cloth(dot(top.x, top.y - 0.6, 3.2), .pompom, folds: false, paint: q) }
        if d.has(.feather) { let p = curve("M 8 2 C 9 -6 13 -12 18 -15 C 18 -8 15 -1 9.4 3 Z"); fill(p, d.paint(.trim).color, .trim); line(p, self.ink(.trim), .trim); line(curve("M 8 3 C 11 -4 14 -9 17 -13.4"), self.ink(.trim), .trim) }
        if d.has(.badge), !["cap", "turban"].contains(d[.shape]) || true, d[.shape] != "turban" { let p = box(-3.4, ["beanie", "slouchy"].contains(d[.shape]) ? 4.6 : -2.6, 6.8, 4, 0.7); fill(p, d.paint(.trim).color, .trim); line(p, self.ink(.trim), .trim) }
    }

    // MARK: Around the neck, on the hands and at the waist

    mutating func scarf() {
        let ink = ink(), inside = d.paint(.lining).color
        func ends(_ all: [(String, String)]) { for (p, e) in all { if d.has(.fringe) { fringe(curve(e), length: 4, part: .body, step: 1) }; let c = curve(p); cloth(c, .body); if d.has(.piping) { line(curve(e).moved(0, -2), d.paint(.trim).color, .trim, width: 1.4, clip: c) } } }
        func loop(_ g: CGFloat = 1) { let p = curve("M -9 -13 C -4 -17.6 4 -17.6 9 -13 C 11 -9 10 -4 7 0 L -7 0 C -10 -4 -11 -9 -9 -13 Z").scaled(g); cloth(p, .body, folds: false); let hole = curve("M -4.6 -10.6 C -2 -13 2 -13 4.6 -10.6 C 5 -8 3 -5 0 -2.6 C -3 -5 -5 -8 -4.6 -10.6 Z").scaled(g); fill(hole, inside, .lining); line(hole, ink, .lining) }
        switch d[.shape] {
        case "loop": let p = curve("M -13 -8 C -9 -15 9 -15 13 -8 C 17 0 12 12 0 13 C -12 12 -17 0 -13 -8 Z"); cloth(p, .body); let h = curve("M -7 -7 C -4 -10 4 -10 7 -7 C 8 -3 4 1 0 2 C -4 1 -8 -3 -7 -7 Z"); fill(h, inside, .lining); line(h, ink, .lining); line(curve("M -13 -4 C -9 6 5 9 13 0 M -12 2 C -6 10 6 11 11 5"), ink, .body, alpha: 0.6, clip: p); if d.has(.fringe) { fringe(curve("M -9 11 C -4 13.6 4 13.6 9 11"), length: 4, part: .body, step: 1) }
        case "square": let p = curve("M 0 -17 L 17 0 L 0 17 L -17 0 Z"); cloth(p, .body); let t = d.paint(.trim).color; line(curve("M 0 -14.6 L 14.6 0 L 0 14.6 L -14.6 0 Z"), t, .trim, width: 2.2, clip: p); if d.has(.piping) { line(curve("M 0 -11 L 11 0 L 0 11 L -11 0 Z"), t, .trim, width: 0.9, clip: p) }; if d.has(.fringe) { fringe(curve("M -17 0 L 0 17 L 17 0"), length: 3.4, part: .body, step: 1) }
        case "neckerchief": let p = curve("M -13 -6 C -5 -9.4 5 -9.4 13 -6 C 8 2 3 9 0 14 C -3 9 -8 2 -13 -6 Z"); cloth(p, .body); line(curve("M -13 -6 C -5 -2 5 -2 13 -6 M -10 -2.6 C -4 1 4 1 10 -2.6"), ink, .body, alpha: 0.7, clip: p); for m in [1, -1] as [CGFloat] { cloth(curve("M \(m * 12) -7 L \(m * 18) -11 L \(m * 18.4) -4 L \(m * 13) -5 Z"), .body, folds: false) }; if d.has(.piping) { line(curve("M -13 -6 C -8 2 -3 9 0 14 C 3 9 8 2 13 -6"), d.paint(.trim).color, .trim, width: 2, clip: p) }; if d.has(.fringe) { fringe(curve("M -11 -2 C -7 4 -3 9 0 14 C 3 9 7 4 11 -2"), length: 3, part: .body, step: 1) }
        case "shawl": let p = curve("M -24 -10 C -8 -14 8 -14 24 -10 C 16 4 6 14 0 18 C -6 14 -16 4 -24 -10 Z"); if d.has(.fringe) { fringe(curve("M -23 -8 C -15 5 -6 14 0 18 C 6 14 15 5 23 -8"), length: 4.4, part: .body, step: 1) }; cloth(p, .body); line(curve("M -18 -10.6 C -10 0 -4 8 0 17 M 18 -10.6 C 10 0 4 8 0 17"), ink, .body, alpha: 0.4, clip: p); if d.has(.piping) { line(curve("M -24 -10 C -16 4 -6 14 0 18 C 6 14 16 4 24 -10"), d.paint(.trim).color, .trim, width: 2.4, clip: p) }
        case "hijab":
            let p = curve("M 0 -19 C 10 -19 13 -11 12 -3 C 13 3 19 6 21 14 C 12 21 -12 21 -21 14 C -19 6 -13 3 -12 -3 C -13 -11 -10 -19 0 -19 Z"); cloth(p, .body); let face = curve("M 0 -14 C 6 -14 7.6 -9 7 -4 C 6.4 0 3 3.4 0 3.6 C -3 3.4 -6.4 0 -7 -4 C -7.6 -9 -6 -14 0 -14 Z"); fill(face, inside, .lining); line(face, ink, .lining)
            line(curve("M 7 -3 C 5 5 -4 9 -14 11 M 6 1 C 4 8 -3 13 -11 16 M -7 -3 C -8 2 -11 5 -16 8 M 8 2 C 12 8 13 12 12 18"), ink, .body, alpha: 0.65, clip: p); if d.has(.piping) { line(curve("M 0 -14 C 6 -14 7.6 -9 7 -4 C 6.4 0 3 3.4 0 3.6 C -3 3.4 -6.4 0 -7 -4 C -7.6 -9 -6 -14 0 -14 Z"), d.paint(.trim).color, .trim, width: 1.2) }; if d.has(.fringe) { fringe(curve("M -20 14.6 C -12 20.6 12 20.6 20 14.6"), length: 3.6, part: .body, step: 1) }
        case "wraps": loop(1.16); cloth(curve("M -10.6 -7 C -4 -1 4 -1 10.6 -7 C 12 -2 8 4 0 4.4 C -8 4 -12 -2 -10.6 -7 Z"), .body, folds: false); ends([("M 0 2 C 3 5 5.4 10 6 24 L -3 24.6 C -3 14 -4 8 -6.4 2.6 Z", "M -2.4 24.2 L 5.4 23.8")])
        default: loop(); ends([("M -1 -4 C 3 -1 6 6 6.6 22 L -2.4 22.6 C -2.6 12 -4 4 -7 -1 Z", "M -1.8 22.2 L 6 21.8"), ("M 2 -5 C -2 0 -6 8 -10 17 L -2 20.4 C 2 12 6 4 8 -1.6 Z", "M -9.4 17 L -2.4 20")])
        }
        printOnTop()
    }

    mutating func glove() {
        let l: CGFloat = switch d[.length] { case "short": 8; case "long": 30; default: 12 }
        pair(9.5, 0.6) { t in
            let p: CGPath = switch t.d[.shape] {
            case "mittens": curve("M -5 \(l) L -5.2 3 C -8 1 -9.8 -2 -10 -5 C -9.4 -7.4 -7 -6.6 -6 -4 L -5 -1.4 C -5.6 -8 -5 -14 0.6 -14 C 7 -14 7.6 -6 5 4 L 5 \(l) Z")
            case "fingerless": curve("M -5 \(l) L -5.2 3 C -8 1 -9 -1 -9.4 -3 L -6.8 -4.6 L -5 -1.6 L -5 -6.6 L 6.6 -6 C 6.4 -2 6 2 5 4 L 5 \(l) Z")
            default: curve("M -5 \(l) L -5.2 3 C -8 1 -9.6 -2 -10 -4.6 C -9.4 -6.4 -7.4 -6 -6.6 -4 L -5 -1 L -5 -10 C -4.6 -11.8 -2.8 -11.8 -2.6 -10 L -2.2 -3 L -1.8 -12.4 C -1.4 -14 0.4 -14 0.6 -12.4 L 0.8 -3 L 1.8 -11.4 C 2.4 -13 4 -12.8 4 -11 L 3.6 -2.4 L 5 -8 C 5.8 -9.4 7.2 -8.8 7 -7.2 C 6.6 -2 6 2 5 4 L 5 \(l) Z")
            }
            t.cloth(p, .body); if t.d[.shape] == "fingerless" { t.line(curve("M -2 -6.4 L -2 -3 M 1 -6.3 L 1 -3 M 4 -6 L 4 -3"), t.ink(), .body, alpha: 0.7) }
            if t.d.has(.stitches) { t.line(curve("M -3 0 L -2.6 5 M 0 -0.4 L 0 5 M 3 0 L 2.6 5"), t.d.paint.color.mixed(with: Tint(hex: 0xF3E6D0), 0.6), .body) }
            let cuff = curve("M -6 \(l - 5) L 6 \(l - 5) L 6 \(l + 1) L -6 \(l + 1) Z").intersection(p); if t.d.has(.furlined) { var q = t.d.paints["lining"] ?? Paint(Tint(hex: 0xF3EAD8)); q.fabric = .fur; t.cloth(curve("M -5.6 \(l - 3.4) L 5.6 \(l - 3.4) L 5.6 \(l + 0.6) L -5.6 \(l + 0.6) Z"), .lining, folds: false, paint: q) } else if t.d.paints["cuffs"] != nil { t.cloth(cuff, .cuffs, folds: false) } else { t.line(curve("M -6 \(l - 5.4) C -2 \(l - 4.4) 2 \(l - 4.4) 6 \(l - 5.4)"), t.ink(), .cuffs, clip: p) }
        }
    }

    mutating func belts() {
        let ink = ink(), shape = d[.shape], w: CGFloat = shape == "wide" ? 7 : shape == "thin" ? 2.4 : 4.2
        if shape == "braces" {
            let p = curve("M -8 -20 C -8 -8 3 4 8 18 M 8 -20 C 8 -8 -3 4 -8 18"); let o = p.copy(strokingWithWidth: 2.6, lineCap: .butt, lineJoin: .round, miterLimit: 4); cloth(o, .body, folds: false); cloth(box(-2.4, -3.4, 4.8, 5.4, 1), .body, folds: false, paint: Paint(.named("chocolate"), .leather)); for (x, y) in [(-8, -20), (8, -20), (-8, 18), (8, 18)] as [(CGFloat, CGFloat)] { let b = box(x - 1.9, y - 2.4, 3.8, 4.8, 0.8); fill(b, gold, .metal); line(b, self.ink(.metal), .metal) }; return
        }
        if shape == "chain" { chain(dot(0, 0, 11), .body, 1.7); chain(curve("M 9 7 C 13 9 14 13 13 18"), .body, 1.7); fill(dot(13, 20, 1.8), d.paint.color, .body); line(dot(13, 20, 1.8), ink, .body); return }
        let ring = dot(0, 0, 11).copy(strokingWithWidth: w, lineCap: .butt, lineJoin: .round, miterLimit: 4), inner = dot(0, 0, 10 - w).copy(strokingWithWidth: w * 0.6, lineCap: .butt, lineJoin: .round, miterLimit: 4)
        cloth(inner, .body, folds: false, paint: Paint(d.paint.color.mixed(with: d.paint(.lining).color, 0.5))); cloth(ring, .body, folds: false)
        let y = 11 - w / 2, end = curve("M 4 \(y) L 19 \(y) C 21 \(y + w * 0.3) 21 \(y + w * 0.7) 19 \(y + w) L 0 \(y + w) Z"); cloth(end, .body, folds: false); fill(dot(12, y + w / 2, 0.5) + dot(15, y + w / 2, 0.5) + dot(18, y + w / 2, 0.5), ink, .body)
        if d.has(.stitches) { line(curve("M 8 \(y + 0.7) L 19 \(y + 0.7) M 8 \(y + w - 0.7) L 19 \(y + w - 0.7)"), d.paint.color.mixed(with: Tint(hex: 0xF3E6D0), 0.6), .body, width: 0.35) }
        if d.has(.studs) { let m = CGMutablePath(); for i in 0..<13 { let a = CGFloat(i) * 27.7 * .pi / 180 + 1.9; m.addPath(dot(cos(a) * 11, sin(a) * 11, 0.7)) }; fill(m, gold, .metal); line(m, self.ink(.metal), .metal) }
        let b = box(1.4, y - 1.4, 5 + w * 0.5, w + 2.8, 1.4); line(b, self.ink(.metal), .metal, width: 2.2); line(b, gold, .metal, width: 1.4); wire(curve("M 2 \(y + w / 2) L \(6.6 + w * 0.5) \(y + w / 2)"), 0.7)
    }

    mutating func ties() {
        let ink = ink()
        switch d[.shape] {
        case "bow": cloth(curve("M -1.6 -2.6 C -6 -7 -13 -7.4 -14.4 -5.4 C -15.6 -2 -15.6 3 -14.4 6 C -13 8 -6 6.6 -1.6 3 Z"), .body, folds: false); cloth(curve("M 1.6 -2.6 C 6 -7 13 -7.4 14.4 -5.4 C 15.6 -2 15.6 3 14.4 6 C 13 8 6 6.6 1.6 3 Z"), .body); line(curve("M -3 -1 C -6 -2 -8 -2 -10 -1.4 M 3 -1 C 6 -2 8 -2 10 -1.4 M -3 1.4 L -8 2.6 M 3 1.4 L 8 2.6"), ink, .body, alpha: 0.7); cloth(box(-2.6, -3.4, 5.2, 7, 1.6), .body, folds: false)
        case "bolo": cord(curve("M -7 -22 C -8 -10 -3 -4 0 0 C 3 -4 8 -10 7 -22 M -0.6 2 C -3 8 -3 14 -3.6 20 M 0.6 2 C 3 8 3 13 3.4 19"), .body, width: 1); for (x, y) in [(-3.7, 20), (3.5, 19)] as [(CGFloat, CGFloat)] { let b = box(x - 0.8, y, 1.6, 4, 0.6); fill(b, gold, .metal); line(b, self.ink(.metal), .metal) }; let o = CGPath(ellipseIn: CGRect(x: -3.4, y: -4.4, width: 6.8, height: 8.8), transform: nil); fill(o, gold, .metal); line(o, self.ink(.metal), .metal); let q = CGPath(ellipseIn: CGRect(x: -2, y: -2.8, width: 4, height: 5.6), transform: nil); fill(q, d.paint(.gem).color, .gem); line(q, self.ink(.gem), .gem)
        case "square": cloth(curve("M -11 11 L -10 -3 L -6 -11 L -2.4 -4 L 1.6 -13 L 5 -4 L 9.4 -9 L 11 11 Z"), .body); line(curve("M -2.4 -4 L -3.6 11 M 5 -4 L 4 11"), ink, .body, alpha: 0.7)
        default: let slim = d[.shape] == "slim", w: CGFloat = slim ? 3.2 : 5, flat = d[.shape] == "knitted", b = flat ? curve("M -2.2 -20 L 2.2 -20 C 2.6 -8 3.8 8 3.8 19 L -3.8 19 C -3.8 8 -2.6 -8 -2.2 -20 Z") : curve("M -2.2 -20 L 2.2 -20 C 3 -8 \(w) 8 \(w) 15 L 0 21 L \(-w) 15 C \(-w) 8 -3 -8 -2.2 -20 Z"); cloth(b, .body, paint: flat && d.paint.fabric == .plain ? Paint(d.paint.color, .knit, d.paint.weave, more: d.paint.more, size: d.paint.size, angle: d.paint.angle) : nil); cloth(curve("M \(slim ? -3 : -4) -25.4 L \(slim ? 3 : 4) -25.4 L 2.4 -19.4 L -2.4 -19.4 Z"), .body, folds: false); if d.paints["metal"] != nil { wire(curve("M \(-w - 0.4) 0 L \(w * 0.7) 0"), 1) }
        }
        printOnTop()
    }

    mutating func eyewear() {
        let t = d.paint.color, lens = d.paint(.lens), glass = lens.color, shape = d[.shape], w: CGFloat = shape == "large" ? 1.25 : shape == "narrow" ? 1.02 : 1
        let one: CGPath = switch shape {
        case "round": dot(8, 0.6, 6); case "aviator": curve("M 1.8 -3.4 C 5 -5 12 -5 14.6 -3 C 15.6 2 12.4 7.4 8.6 7.4 C 4.6 7.4 1.4 2 1.8 -3.4 Z"); case "cat": curve("M 1.8 -1.6 C 5 -4.4 11 -5 16.4 -6.6 C 16.2 -1 14.4 5 8.6 5 C 4 5 1.6 2 1.8 -1.6 Z")
        case "narrow": box(1.8, -2.4, 13, 6, 2.4); case "sport": curve("M 1 -3 C 6 -4.6 12 -4.6 16.6 -2.4 C 16 2 12 4.6 7.6 4.4 C 4 4 2 1.4 1 -3 Z"); case "half": curve("M 1.8 0 L 14.4 0 C 14.4 4 11.6 6 8 6 C 4.4 6 1.8 4 1.8 0 Z")
        case "large": curve("M 1.6 -3.6 C 2 -5.8 13.4 -5.8 14.4 -3.6 C 15 3 11.4 6.6 8 6.6 C 4.6 6.6 1 3 1.6 -3.6 Z"); default: curve("M 1.6 -3 C 2 -4.8 13.6 -4.8 14.4 -3 C 14.8 0 14.4 3 13.4 4.4 C 12 5.8 4 5.8 2.8 4.4 C 1.6 3 1.4 0 1.6 -3 Z")
        }
        let r = one.scaled(w), e = r.boundingBox, y = shape == "half" ? e.minY + 0.6 : -1 * w
        if d.has(.charm) { chain(curve("M \(-e.maxX - 1) \(y) C \(-e.maxX - 4) 14 \(e.maxX + 4) 14 \(e.maxX + 1) \(y)"), .metal, 0.7) }
        wire(curve("M \(-e.maxX) \(y) C \(-e.maxX - 3) \(y - 3) \(-e.maxX + 1) \(y - 6.4) \(-e.maxX + 5) \(y - 6.4) M \(e.maxX) \(y) C \(e.maxX + 3) \(y - 3) \(e.maxX - 1) \(y - 6.4) \(e.maxX - 5) \(y - 6.4)"), shape == "aviator" ? 0.7 : 1.2, .body)
        for q in [r, r.flipped] { fill(q, glass, .lens, alpha: glass.lightness > 65 ? 0.45 : 0.92); weaveOn(q, lens); let b = q.boundingBox; line(curve("M \(b.minX + b.width * 0.28) \(b.midY + 0.6) L \(b.minX + b.width * 0.5) \(b.minY + 1.6)"), Self.light, .lens, width: 0.8, alpha: 0.75, clip: q); wire(q, shape == "aviator" || shape == "half" ? 0.7 : 1.5, .body) }
        wire(curve("M \(-e.minX) \(y) C -0.6 \(y - 1.4) 0.6 \(y - 1.4) \(e.minX) \(y)" + (shape == "aviator" ? " M \(-e.minX - 1) -4 L \(e.minX + 1) -4" : "")), shape == "aviator" || shape == "half" ? 0.7 : 1.3, .body)
        _ = t
    }
    private mutating func weaveOn(_ p: CGPath, _ k: Paint) { guard k.weave != .plain else { return }; cloth(p, .lens, folds: false, edge: false, paint: Paint(k.color, .plain, k.weave, more: k.more, size: k.size, angle: k.angle)) }

    // MARK: Jewelry and watches

    private mutating func stone(_ p: CGPath) { let t = d.paint(.gem).color, b = p.boundingBox; fill(p, t, .gem); fill(curve("M \(b.minX + b.width * 0.3) \(b.midY) L \(b.midX) \(b.minY + b.height * 0.2) L \(b.midX) \(b.midY) Z"), Self.light, .gem, alpha: 0.6, clip: p); line(p, self.ink(.gem), .gem) }
    mutating func jewelry() {
        let ink = ink(), main = d.paint.color, u = "M -11 -14 C -13 2 -7 10 0 10.6 C 7 10 13 2 11 -14"
        func solid(_ p: CGPath) { fill(p, main, .body); fill(p.boundingBox.width > 3 ? curve("M \(p.boundingBox.minX) \(p.boundingBox.minY) L \(p.boundingBox.midX) \(p.boundingBox.minY) L \(p.boundingBox.minX + p.boundingBox.width * 0.2) \(p.boundingBox.maxY) L \(p.boundingBox.minX) \(p.boundingBox.maxY) Z") : CGMutablePath(), Self.light, .body, alpha: 0.3, clip: p); line(p, ink, .body) }
        func charms(_ at: [(CGFloat, CGFloat)]) { let all: [Motif] = [.star, .heart, .moon, .leaf, .circle]; for (i, (x, y)) in at.enumerated() { wire(curve("M \(x) \(y) L \(x) \(y + 1.6)"), 0.4, .body); let p = Self.motif(all[i % 5]).scaled(3.6).moved(x, y + 3.4); fill(p, main, .body); line(p, ink, .body) } }
        switch d[.shape] {
        case "pearls": beads(curve(u), 1.7, .body); if d.has(.charm) { stone(dot(0, 14, 2.4)) }
        case "chain": chain(curve(u), .body, 1.5); if d.has(.charm) { charms([(0, 12)]) }
        case "pendant": wire(curve(u), 0.7, .body); solid(dot(0, 11.4, 1.1)); stone(curve("M 0 12 C 4 15.4 4.2 19.4 0 21.4 C -4.2 19.4 -4 15.4 0 12 Z")); if d.has(.charm) { charms([(-5.6, 8.4), (5.6, 8.4)]) }
        case "choker": let p = curve("M -10 -5 C -6 -9 6 -9 10 -5 C 12 0 6 5.6 0 5.6 C -6 5.6 -12 0 -10 -5 Z"); let o = p.copy(strokingWithWidth: 3, lineCap: .butt, lineJoin: .round, miterLimit: 4); cloth(o, .body, folds: false); wire(curve("M 0 7 L 0 9"), 0.5); stone(dot(0, 10.6, 1.9))
        case "hoops": for x in [-8, 8] as [CGFloat] { wire(dot(x, 2, 6), 1.5, .body); solid(dot(x, -4, 0.9)); if d.has(.charm) { charms([(x, 8.6)]) } }
        case "studs": for x in [-6, 6] as [CGFloat] { stone(dot(x, 0, 3.2)); wire(dot(x, 0, 3.6), 0.8, .body); if d.has(.charm) { charms([(x, 4)]) } }
        case "drops": for x in [-6.4, 6.4] as [CGFloat] { wire(curve("M \(x) -4 C \(x - 0.4) -9 \(x + 4) -10 \(x + 3.4) -5.4"), 0.7, .body); solid(dot(x, -3, 1.2)); wire(curve("M \(x) -2 L \(x) 2"), 0.5, .body); stone(curve("M 0 0 C 3.4 3.6 3.4 7.4 0 9 C -3.4 7.4 -3.4 3.6 0 0 Z").moved(x, 2)); if d.has(.charm) { charms([(x, 11)]) } }
        case "ring": wire(CGPath(ellipseIn: CGRect(x: -8, y: -4, width: 16, height: 16), transform: nil), 1.8, .body); stone(curve("M -4 -9.4 L 4 -9.4 L 6 -7 L 0 -1.6 L -6 -7 Z")); line(curve("M -6 -7 L 6 -7 M -2 -7 L 0 -1.6 L 2 -7"), self.ink(.gem), .gem, width: 0.4); if d.has(.charm) { stone(dot(-7, -3.4, 1.2)); stone(dot(7, -3.4, 1.2)) }
        case "bracelet": chain(CGPath(ellipseIn: CGRect(x: -12, y: -7, width: 24, height: 15), transform: nil), .body, 1.4); if d.has(.charm) { charms([(-6, 7.6), (0, 9), (6, 7.6)]) } else { stone(dot(0, 8, 1.9)) }
        case "anklet": wire(CGPath(ellipseIn: CGRect(x: -12, y: -7, width: 24, height: 15), transform: nil), 0.8, .body); charms([(-9, 5), (-4.6, 7.6), (0, 8.4), (4.6, 7.6), (9, 5)]); if d.has(.charm) { stone(dot(-11.6, 0, 1.3)); stone(dot(11.6, 0, 1.3)) }
        case "bangles": for (y, w) in [(-6, 12.4), (-1, 12), (4, 12.6)] as [(CGFloat, CGFloat)] { wire(CGPath(ellipseIn: CGRect(x: -w, y: y - 5, width: w * 2, height: 11), transform: nil), 1.5, .body) }; if d.has(.charm) { charms([(0, 10)]) }
        case "brooch": let m = CGMutablePath(); for i in 0..<8 { m.addPath(curve("M 0 -2.6 C 2.6 -5 2.4 -8 0 -9.6 C -2.4 -8 -2.6 -5 0 -2.6 Z").turned(CGFloat(i) * 45)) }; fill(m, main, .body); line(m, ink, .body); stone(dot(0, 0, 3)); if d.has(.charm) { charms([(0, 9.6)]) }
        case "cufflinks": for x in [-6, 6] as [CGFloat] { wire(curve("M \(x + 1) 3 L \(x + 4) 8"), 1, .body); solid(CGPath(ellipseIn: CGRect(x: x + 1.8, y: 7, width: 5, height: 2.6), transform: nil)); solid(dot(x, 0, 4.6)); stone(dot(x, 0, 3)) }
        case "hairclip": let p = curve("M -13 2 C -8 -3 8 -4.6 13 -2 C 14.6 -0.6 14 1.6 12 1.6 C 6 0.4 -6 1.6 -11 4.4 C -13.6 5 -14.4 3.4 -13 2 Z"); solid(p); stone(dot(-6, 0.4, 1.3)); stone(dot(0, -0.9, 1.6)); stone(dot(6, -1.1, 1.3)); if d.has(.charm) { charms([(-11, 4.6)]) }
        default: wire(curve(u), 0.8, .body); for (x, y) in [(-7.8, 6.6), (0, 10.6), (7.8, 6.6)] as [(CGFloat, CGFloat)] { stone(dot(x, y, 1.9)) }; if d.has(.charm) { charms([(0, 12.4)]) }
        }
    }

    mutating func watch() {
        let case0 = d.paint(.metal).color, rim = ink(.metal), face = d.paint(.face), s = d.paint(.straps), shape = d[.shape]
        if shape == "pocket" { chain(curve("M 0 -12 C -4 -20 8 -22 13 -15 C 16 -11 18 -8 19 -4"), .straps, 1); wire(dot(0, -11, 2), 0.8) }
        else if d[.handle] == "strap" { cloth(curve("M -4 -18 C -2 -19.4 2 -19.4 4 -18 L 4.8 -6 L -4.8 -6 Z"), .straps, folds: false); cloth(curve("M -4.8 6 L 4.8 6 L 4 18 C 2 20 -2 20 -4 18 Z"), .straps, folds: false); fill(dot(0, 11, 0.5) + dot(0, 13.4, 0.5) + dot(0, 15.8, 0.5), Pen.ink(for: s.color), .straps) }
        else { for y in stride(from: -18, through: 15.6, by: 2.8) as StrideThrough<CGFloat> where abs(y + 1.4) > 6 { cloth(box(-4.4, y, 8.8, 2.8, 0.7), .straps, folds: false, paint: Paint(s.color)); if d[.handle] == "links" { line(curve("M -1.6 \(y) L -1.6 \(y + 2.8) M 1.6 \(y) L 1.6 \(y + 2.8)"), Pen.ink(for: s.color), .straps, width: 0.4) } else { line(curve("M -4 \(y + 1) L 4 \(y + 1.8) M -4 \(y + 1.8) L 4 \(y + 1)"), Pen.ink(for: s.color), .straps, width: 0.25, alpha: 0.7) } } }
        let square = shape == "square" || shape == "digital", o = square ? box(-7.4, -8, 14.8, 16, 3) : dot(0, 0, 8.4), i = square ? box(-5.6, -6.2, 11.2, 12.4, 1.8) : dot(0, 0, 6.4)
        fill(box(7, -1.2, 2.4, 2.4, 0.6), case0, .metal); line(box(7, -1.2, 2.4, 2.4, 0.6), rim, .metal); fill(o, case0, .metal); line(o, rim, .metal); cloth(i, .face, folds: false)
        let hands = face.color.lightness < 45 ? Tint(hex: 0xF3EAD8) : Tint(hex: 0x35201A)
        if shape == "digital" { fill(Lettering.path("10:24", .sport, height: 4).moved(0, 0), hands, .face) } else { let m = CGMutablePath(); for n in 0..<12 { let a = CGFloat(n) * .pi / 6, r: CGFloat = 5.3; m.addPath(dot(cos(a) * r, sin(a) * r * (square ? 1.05 : 1), n % 3 == 0 ? 0.5 : 0.26)) }; fill(m, hands, .face); line(curve("M 0 -3.9 L 0 0 L 2.8 1.6"), hands, .face, width: 0.9); fill(dot(0, 0, 0.6), hands, .face) }
    }

    // MARK: Worn underneath

    mutating func sock() {
        let shape = d[.shape], h: CGFloat = switch d[.length] { case "low": 5; case "ankle": 9; case "knee": 30; default: 17 }
        pair(7, -2) { t in
            let p = curve("M -5 \(-h) L 4.6 \(-h) C 4.4 -4 4.6 0 6 1.4 C 9 3 13 4 14.6 6.4 C 15.8 10 13 11.6 9.6 11.6 C 4 11.6 -1 11 -4.4 7.4 C -6.4 4 -5 -4 -5 \(-h) Z"), main = t.d.paint.color; t.cloth(p, .body)
            let tip = t.d.paints["toe"]?.color ?? (shape == "toes" ? main.lightness > 60 ? .named("rust") : .named("cream") : nil)
            for q in ["M -6.6 3 C -2 2 0 5 -0.4 12 L -9 12 Z", "M 11.4 2 C 9.4 6 9.8 9 11 13 L 18 13 L 18 2 Z"] { let c = curve(q); if let tip { t.fill(c, tip, .toe, clip: p) } else { t.fill(c, t.ink(), .toe, alpha: 0.16, clip: p) }; t.line(c, t.ink(), .toe, alpha: 0.6, clip: p) }
            if shape == "sport" { let k = t.d.paints["cuffs"]?.color ?? (main.lightness > 60 ? .named("navy") : .named("cream")); for y in [3, 5.4] as [CGFloat] where y < h { t.line(curve("M -8 \(-h + y) L 8 \(-h + y)"), k, .cuffs, width: 1.1, clip: p) } }
            else if shape == "ruffled" { t.cloth(curve("M -6.4 \(-h + 3.4) Q -5 \(-h + 5) -4 \(-h + 3.4) Q -2.6 \(-h + 5) -1.4 \(-h + 3.4) Q 0 \(-h + 5) 1.2 \(-h + 3.4) Q 2.6 \(-h + 5) 3.8 \(-h + 3.4) Q 5 \(-h + 5) 6 \(-h + 3.4) L 5 \(-h - 0.6) L -5.4 \(-h - 0.6) Z"), .cuffs, folds: false) }
            else if shape == "slipper" { let s = curve("M -6 8.6 C 0 12 10 11.8 16 9 L 16 14 L -8 14 Z"); t.fill(s, Tint(hex: 0x8A5A38), .toe, clip: p); t.line(s, t.ink(), .toe, clip: p) }
            if shape != "ruffled" { let c = curve("M -8 \(-h - 1) L 8 \(-h - 1) L 8 \(-h + 3) L -8 \(-h + 3) Z").intersection(p); if t.d.paints["cuffs"] != nil, shape != "sport" { t.cloth(c, .cuffs, folds: false) } else if shape != "sport" { let m = CGMutablePath(); for x in stride(from: -4, through: 4, by: 1.6) { m.addPath(curve("M \(x) \(-h + 0.4) L \(x) \(-h + 2.8)")) }; t.line(m, t.ink(), .cuffs, width: 0.4, alpha: 0.7, clip: p); t.line(curve("M -8 \(-h + 3) L 8 \(-h + 3)"), t.ink(), .cuffs, clip: p) } }
        }
    }
    mutating func brief() {
        let ink = ink(), shape = d[.shape]
        let p: CGPath = switch shape {
        case "boxer": both("M 0 -11 L 15 -11 C 17 -4 18 4 18.4 14 L 2 14.8 L 0 7"); case "trunk": both("M 0 -10 L 14.6 -10 C 16.4 -4 16.8 2 16.4 9.4 C 11 11 6 11 2.4 10.4 L 0 7.6"); case "high": both("M 0 -17 L 12.6 -17 C 15 -11 16.4 -5 16 0 C 10 2.4 5.4 6 3.6 11.4 L 0 11.8")
        case "thong": both("M 0 -7 L 15 -9.4 L 15.4 -6 C 9 -3 3.6 2 2 11 L 0 11.2"); case "shapewear": both("M 0 -19 L 12.4 -19 C 13 -12 17 -6 17.4 0 C 17.6 8 16.6 16 15.4 22 L 2.2 22.6 L 0 9"); default: both("M 0 -9 L 15 -9 C 16 -5 16 -2 15.4 1 C 10 2.4 5.4 6 3.6 11.4 L 0 11.8")
        }
        let y = p.boundingBox.minY, e = p.boundingBox.maxY; cloth(p, .body); print(on: p)
        if shape != "thong" { let b = curve("M -20 \(y - 1) L 20 \(y - 1) L 20 \(y + 2.8) C 6 \(y + 4) -6 \(y + 4) -20 \(y + 2.8) Z").intersection(p); if d.paints["hem"] != nil { cloth(b, .hem, folds: false) } else { line(curve("M -20 \(y + 2.8) C -6 \(y + 4) 6 \(y + 4) 20 \(y + 2.8)"), ink, .hem, clip: p) } }
        if ["boxer", "trunk"].contains(shape) { line(curve("M -2.4 \(y + 3.6) C -2.6 0 -2 4 0 7 M 2.4 \(y + 3.6) L 2.4 1"), ink, .body, alpha: 0.7, clip: p); line(curve("M -20 \(e - 2.4) L 20 \(e - 2.4)"), ink, .body, alpha: 0.5, clip: p) } else if shape == "brief" || shape == "high" { line(curve("M -15 0 C -9 1.6 -5 5 -3 11 M 15 0 C 9 1.6 5 5 3 11"), ink, .body, alpha: 0.5, clip: p) }
        if d.has(.lace) { if ["boxer", "trunk", "shapewear"].contains(shape) { for m in [1, -1] as [CGFloat] { let x = p.boundingBox.maxX - 0.6; cloth(Self.scallops(from: CGPoint(x: m > 0 ? 2.4 : -x, y: e - 0.4), to: CGPoint(x: m > 0 ? x : -2.4, y: e - 0.4), 2.4), .trim, folds: false) } } else { cloth(Self.scallops(from: CGPoint(x: -14.4, y: y + 2.4), to: CGPoint(x: 14.4, y: y + 2.4), 2.6), .trim, folds: false) } }
        if d.has(.bow) { bow(CGPoint(x: 0, y: y + 3), 2, .trim, tails: false) }
    }
    mutating func bra() {
        let ink = ink(), shape = d[.shape], two = shape == "bikini", up: CGFloat = two ? -9 : 0; let strap = d.paint(.straps).color
        func straps(_ s: String, _ w: CGFloat = 1) { let p = curve(s).moved(0, up); cord(p + p.flipped, .straps, width: w, tint: strap) }
        func cup(_ s: String) { let p = curve(s).moved(0, up); cloth(p, .body, folds: false); cloth(p.flipped, .body, folds: false) }
        switch shape {
        case "sport": let p = both("M 0 -7 C 5 -7 6.6 -11 7 -16 L 10.4 -16 C 10.6 -8 12 -4 16 -2 L 16 10 L 0 10.4"); cloth(p, .body); let b = curve("M -20 6 L 20 6 L 20 12 L -20 12 Z").intersection(p); if d.paints["under"] != nil { cloth(b, .under, folds: false) } else { line(curve("M -20 6 C -6 7 6 7 20 6"), ink, .under, clip: p) }; line(curve("M -10 5.6 C -9 0 -4 -1 0 -0.6 C 4 -1 9 0 10 5.6"), ink, .body, alpha: 0.4, clip: p)
        case "bandeau": let p = both("M 0 -2.4 C 6 -5.6 12 -5 16 -3.4 L 16 6.4 C 10 7.4 5 7 0 6"); cloth(p, .body); line(curve("M 0 -2.4 L 0 6 M -1.4 -2 L -1.8 5.6 M 1.4 -2 L 1.8 5.6"), ink, .body, alpha: 0.7, clip: p)
        case "triangle", "bikini": straps("M 7 -7 C 7 -12 6 -15 4.6 -18 M 14.6 5 C 17 5.6 19 5 21 3.6", 0.9); cup("M 7 -7.4 C 10 -4 14 1 15 5.6 L 1.4 5.6 C 2.6 1 5 -4 7 -7.4 Z"); let l = curve("M -1.6 5.6 L 1.6 5.6").moved(0, up); cord(l, .straps, width: 0.9, tint: strap)
        case "soft": straps("M 9 -1 C 9.6 -8 8 -13 6 -16", 1.1); let p = both("M 0 1.6 C 4 0 7 -3 9 -5 C 12 -4 14.6 -1 16.4 3 L 16.4 8 C 10 9.6 5 9 0 8"); cloth(p, .body); line(curve("M -16.4 5.4 C -8 7 8 7 16.4 5.4 M 0 1.6 L 0 8"), ink, .body, alpha: 0.6, clip: p)
        case "tankini": straps("M 9 -8 C 9.4 -13 8.4 -16 7 -19", 1.4); let p = both("M 0 -6 C 4 -6 7 -7 9 -9 C 11 -6 13 -4 14.6 -3 C 14 6 15 14 16.4 22 L 0 22.6"); cloth(p, .body); line(curve("M -14.6 2 C -6 4 6 4 14.6 2"), ink, .body, alpha: 0.6, clip: p); let b = both("M 0 26 L 14.6 26 C 15.4 29 15 31 14 33 C 9 34 5.4 37 3.4 41 L 0 41.4"); cloth(b, .under)
        default: straps("M 9 -1 C 9.6 -8 8 -13 6 -16 M 14 5 C 17 4 19 2 20 0"); cup("M 0.6 4 C 2 0 6 -3.6 9.4 -3.4 C 13 -3 15.6 2 15 7 C 11 9.8 4 9.6 0.6 7.6 Z"); let l = curve("M 3 6 C 6 3 11 2.6 14.4 4"); line(l + l.flipped, ink, .body, alpha: 0.6)
        }
        if two { let p = both("M 0 6 L 14.4 5 L 15 9 C 9 11 4.6 15 3.2 21 L 0 21.4"); cloth(p, .under); line(curve("M -20 8.4 C -6 9.8 6 9.8 20 8.4"), self.ink(.under), .under, alpha: 0.6, clip: p); if d.has(.bow) { for m in [1, -1] as [CGFloat] { bow(CGPoint(x: m * 15, y: 7), 2.4, .under, tails: true) } } }
        if d.has(.lace) { if ["cups", "triangle", "bikini"].contains(shape) { for m in [1, -1] as [CGFloat] { let a = CGPoint(x: 2, y: 7.4 + up - (shape == "cups" ? 0.4 : 1.8)), b = CGPoint(x: 14.6, y: 7.2 + up - (shape == "cups" ? 0 : 1.6)); cloth(m > 0 ? Self.scallops(from: a, to: b, 2.2) : Self.scallops(from: a, to: b, 2.2).flipped, .trim, folds: false) } } else { let y: CGFloat = shape == "sport" ? 10 : shape == "bandeau" ? 6.4 : shape == "tankini" ? 22 : 8; cloth(Self.scallops(from: CGPoint(x: -15.6, y: y), to: CGPoint(x: 15.6, y: y), 2.4), .trim, folds: false) } }
        if d.has(.bow) { bow(CGPoint(x: 0, y: (shape == "sport" ? -6 : shape == "tankini" ? -5 : 4.6) + up), 1.9, .trim, tails: false) }
    }

    // MARK: Draped, and folded

    mutating func drape() {
        let shape = d[.shape], ink = ink(), k: CGFloat = switch d[.length] { case "short": 0.76; case "long": 1.3; default: 1 }, trim = d.paint(.trim).color
        func hood() { guard d[.hood] == "hood" else { return }; let o = both("M 0 -9 C 7 -9.4 13 -5 12.8 1.8 C 12 7 5 9.6 0 13"), h = both("M 0 -5 C 4.4 -5.2 9 -2.6 8.4 1.4 C 7.4 5 4 6.4 0 9.4"); cloth(o, .hood, folds: false); fill(h, d.paint(.lining).color, .lining); line(h, self.ink(.hood), .hood) }
        func edges(_ p: CGPath, _ hem: String) { if d.has(.embroidery) { let h = curve(hem); line(h.moved(0, -5), trim, .trim, width: 1.6, clip: p); beads2(h.moved(0, -9), p); line(h.moved(0, -13), trim, .trim, width: 0.9, clip: p) }; if d.has(.piping) { line(p, trim, .trim, width: 2.6, clip: p); line(p, ink, .body) }; if d.has(.fringe) { fringe(curve(hem), length: 7, part: .body) } }
        switch shape {
        case "cape": let e = 92 * k, h = 28 + 11 * k, p = both("M 0 3 L 8.4 0 C 14 3 20 6 23 13 C \(27) 30 \(h) \(e - 30) \(h) \(e) C \(h * 0.6) \(e + 3) \(h * 0.3) \(e + 3) 0 \(e + 2)"); fill(curve("M -8.4 0 C -4 -3 4 -3 8.4 0 L 5 6 L -5 6 Z"), d.paint(.lining).color, .lining); cloth(p, .body); let open = curve("M 0 3 L \(5 * k) \(e + 4) L \(-5 * k) \(e + 4) Z"); fill(open, d.paint(.lining).color, .lining, clip: p); line(open, ink, .body, clip: p); line(curve("M 15 10 C 18 40 \(h * 0.6) \(e - 30) \(h * 0.6) \(e + 4) M -15 10 C -18 40 \(-h * 0.6) \(e - 30) \(-h * 0.6) \(e + 4)"), ink, .body, alpha: 0.55, clip: p); edges(p, "M \(-h) \(e) C \(-h * 0.6) \(e + 3) \(-h * 0.3) \(e + 3) 0 \(e + 2) C \(h * 0.3) \(e + 3) \(h * 0.6) \(e + 3) \(h) \(e)")
            if d[.hood] != "hood" { let c = curve("M 0 7 L 8 13 L 13 3 L 8 -2.4 Z"); cloth(c, .collar, folds: false); cloth(c.flipped, .collar, folds: false) }
        case "shawl": let p = curve("M -32 6 C -20 0 -8 -1 0 2 C 8 -1 20 0 32 6 C 24 24 10 40 0 \(50 * k) C -10 40 -24 24 -32 6 Z"); if d.has(.fringe) { fringe(curve("M -31 8 C -23 25 -10 40 0 \(50 * k) C 10 40 23 25 31 8"), length: 6, part: .body) }; cloth(p, .body); line(curve("M -20 2 C -14 16 -6 30 0 \(49 * k) M 20 2 C 14 16 6 30 0 \(49 * k) M -9 0.6 C -5 5 5 5 9 0.6"), ink, .body, alpha: 0.5, clip: p); if d.has(.piping) || d.has(.embroidery) { line(curve("M -32 6 C -24 24 -10 40 0 \(50 * k) C 10 40 24 24 32 6"), trim, .trim, width: 4, clip: p) }
        case "sari", "toga":
            let sari = shape == "sari", e = 112 * k, h: CGFloat = 27
            if sari { let b = both("M 0 13 C 5 13 9 8 10 2 L 17 4 C 21 6 25 10 27.6 21 L 21 24 L 20.4 34 L 0 35"); cloth(b, .under) }
            let s = both("M 0 \(sari ? 42 : 34) L 19 \(sari ? 42 : 30) C 23 56 \(h - 2) \(e - 30) \(h) \(e) C \(h * 0.6) \(e + 2) \(h * 0.3) \(e + 2) 0 \(e + 2)"); cloth(s, .body); let m = CGMutablePath(); for x in [-6, -3, 0, 3, 6] as [CGFloat] { m.addPath(curve("M \(x * 0.6) 46 C \(x * 0.8) 70 \(x * 1.5) \(e - 24) \(x * 1.8) \(e + 3)")) }; line(m, ink, .body, alpha: 0.7, clip: s); let hem = curve("M -40 \(e - 1.4) C -10 \(e + 0.6) 10 \(e + 0.6) 40 \(e - 1.4)"); if sari || d.has(.piping) { line(hem, trim, .trim, width: 4.6, clip: s) }
            let q = curve("M 9 1.4 C 13 1 17 2 20 4.4 C 12 20 2 36 -19 \(sari ? 50 : 56) C -21 46 -21 38 -19.6 30 C -8 24 4 12 9 1.4 Z"), tail = curve("M 12 1.6 L 20 4.6 C 24 22 28 50 27 \(sari ? 82 : 66) L 14 \(sari ? 84 : 68) C 16 50 13 24 11 6 Z"); cloth(tail, .body, folds: false); if sari || d.has(.piping) { line(curve("M 27 \(sari ? 82 : 66) L 14 \(sari ? 84 : 68)"), trim, .trim, width: 7, clip: tail) }; cloth(q, .body); line(curve("M 13 6 C 6 20 -4 32 -19 40 M 16 6 C 8 24 -2 36 -19 46"), ink, .body, alpha: 0.6, clip: q); if sari || d.has(.piping) { line(curve("M 9 1.4 C 4 12 -8 24 -19.6 30"), trim, .trim, width: 3.4, clip: q) }
            if d.has(.embroidery) { beads2(curve("M -26 \(e - 8) L 26 \(e - 8)"), s) }; if d.has(.fringe) { fringe(curve("M 27 \(sari ? 82 : 66) L 14 \(sari ? 84 : 68)"), length: 6, part: .body) }
        case "wrapcloth": let e = 96 * k, p = both("M 0 14 C 8 12 16 12 21 16 C 22 40 25 \(e - 30) 25 \(e) C 14 \(e + 2) 8 \(e + 2) 0 \(e + 2)"); cloth(p, .body); line(curve("M 12 13 C 8 40 2 \(e - 30) -6 \(e + 4) M -21 22 C -6 26 6 22 14 14 M -21 30 C -6 34 8 28 15 15"), ink, .body, alpha: 0.7, clip: p); cloth(curve("M 11 12 C 14 6 19 8 18 13 C 16 18 12 17 11 12 Z"), .body, folds: false); edges(p, "M -25 \(e) C -14 \(e + 2) 14 \(e + 2) 25 \(e)")
        case "robe": let e = 118 * k, p = both("M 0 12 L 8 0 L 22 5 C 34 18 41 40 42 64 L 30 68 C 30 \(e - 20) 32 \(e - 10) 32 \(e) L 0 \(e + 1)"); cloth(p, .body); line(curve("M 0 12 L 0 \(e + 2) M 27 30 C 28 46 29 56 30 68 M -27 30 C -28 46 -29 56 -30 68"), ink, .body, clip: p); let m = CGMutablePath(); for x in [-12, -7, 7, 12] as [CGFloat] { m.addPath(curve("M \(x) 4 L \(x * 1.4) \(e)")) }; line(m, ink, .body, alpha: 0.5, clip: p); edges(p, "M -32 \(e) L 32 \(e)")
        default: let e = 64 * k, p = both("M 0 9 C 3 9 6.4 5 8 0 C 18 3 28 8 39 \(24 * k) C 41 \(30 * k) 41 \(36 * k) 40 \(40 * k) C 26 \(52 * k) 12 \(60 * k) 0 \(e)"); if d.has(.fringe) { fringe(curve("M -40 \(40 * k) C -26 \(52 * k) -12 \(60 * k) 0 \(e) C 12 \(60 * k) 26 \(52 * k) 40 \(40 * k)"), length: 7, part: .body) }; fill(curve("M -8 0 C -4 -3 4 -3 8 0 L 5 9 L -5 9 Z"), d.paint(.lining).color, .lining); line(curve("M -8 0 C -4 -3 4 -3 8 0"), ink, .lining); cloth(p, .body); line(curve("M 12 3 C 17 20 18 36 16 60 M -12 3 C -17 20 -18 36 -16 60"), ink, .body, alpha: 0.4, clip: p); if d.has(.piping) { line(curve("M -40 \(40 * k) C -26 \(52 * k) -12 \(60 * k) 0 \(e) C 12 \(60 * k) 26 \(52 * k) 40 \(40 * k)"), trim, .trim, width: 5, clip: p) }; if d.has(.embroidery) { line(curve("M -40 \(32 * k) C -26 \(44 * k) -12 \(52 * k) 0 \(e - 8) C 12 \(52 * k) 26 \(44 * k) 40 \(32 * k)"), trim, .trim, width: 1.6, clip: p); beads2(curve("M 0 9 C 3 9 6.4 5 8 0 M 0 9 C -3 9 -6.4 5 -8 0"), p) }
        }
        printOnTop()
        hood()
        switch d[.closing] { case "clasp": wire(curve("M -5 8 C -2 10.4 2 10.4 5 8"), 1); for x in [-5.6, 5.6] as [CGFloat] { fill(dot(x, 7.4, 1.8), gold, .metal); line(dot(x, 7.4, 1.8), self.ink(.metal), .metal) }; case "buttons": let t = d.paint(.closing).color; for i in 0..<4 { let y = 16 + CGFloat(i) * 10 * k; fill(dot(0, y, 1.4), t, .closing); line(dot(0, y, 1.4), Pen.ink(for: t), .closing, alpha: 0.6) }; default: break }
    }
    private mutating func beads2(_ along: CGPath, _ clip: CGPath) { let m = CGMutablePath(); for r in along.rings(3) { for q in r { m.addPath(curve("M 0 -1.2 L 1 0 L 0 1.2 L -1 0 Z").moved(q.x, q.y)) } }; fill(m, d.paint(.trim).color, .trim, clip: clip) }

    mutating func folded() {
        let ink = ink(), trim = d.paint(.trim).color
        switch d[.shape] {
        case "towel": for (n, w) in [(2, 16.0), (1, 15.6), (0, 15.8)] as [(Int, CGFloat)] { let y = 6 + CGFloat(n) * 5.6; cloth(curve("M \(-w) \(y - 5.4) L \(w - 1) \(y - 5.4) C \(w + 1.8) \(y - 4.4) \(w + 1.8) \(y - 0.6) \(w - 1) \(y) L \(-w) \(y) Z"), .body, folds: false) }; let p = curve("M -9 0.6 L 9 0.6 L 9 14 L -9 14 Z"); cloth(p, .body); if d.has(.piping) { line(curve("M -9 11 L 9 11"), trim, .trim, width: 1.6, clip: p) }
        case "umbrella": let p = curve("M 0 -18 C 13 -18 20 -9 21 0 C 17 -3 13 -3 10.6 0 C 7 -3 3.6 -3 0 0 C -3.6 -3 -7 -3 -10.6 0 C -13 -3 -17 -3 -21 0 C -20 -9 -13 -18 0 -18 Z"); wire(curve("M 0 -20.4 L 0 17 C 0 21 6 21 6 17"), 1, tint: d.paints["metal"]?.color ?? Tint(hex: 0x8A5A38)); cloth(p, .body); line(curve("M 0 -18 C 7 -14 10 -7 10.6 0 M 0 -18 C -7 -14 -10 -7 -10.6 0 M 0 -18 L 0 0"), ink, .body, alpha: 0.8, clip: p); if d.has(.piping) { line(curve("M 21 0 C 17 -3 13 -3 10.6 0 C 7 -3 3.6 -3 0 0 C -3.6 -3 -7 -3 -10.6 0 C -13 -3 -17 -3 -21 0"), trim, .trim, width: 1.4) }; print(on: p)
        case "apron": cord(curve("M -7.6 -18 C -8 -28 8 -28 7.6 -18"), .body, width: 1.4); cord(curve("M -15 0 C -20 1 -21 6 -20 11 M 15 0 C 20 1 21 6 20 11"), .body, width: 1.4); let p = both("M 0 -18 L 8.4 -18 C 8.6 -8 11 -2 15.6 0 L 16 28 L 0 28.6"); cloth(p, .body); print(on: p); let q = box(-8, 6, 16, 10, 1.4); cloth(q, .pockets, folds: false); line(curve("M 0 6 L 0 16"), ink, .pockets, alpha: 0.7); if d.has(.piping) { line(p, trim, .trim, width: 1.4) }
        default: for (n, w) in [(2, 16.0), (1, 15.2), (0, 15.8)] as [(Int, CGFloat)] { let y = 2 + CGFloat(n) * 5; cloth(curve("M \(-w) \(y - 5) C \(-w * 0.4) \(y - 6) \(w * 0.4) \(y - 6) \(w - 1) \(y - 5) C \(w + 1.4) \(y - 4) \(w + 1.4) \(y) \(w - 1) \(y + 0.4) C \(w * 0.4) \(y + 1) \(-w * 0.4) \(y + 1) \(-w) \(y + 0.4) Z"), .body, folds: false, paint: n == 1 ? Paint(d.paint.color.mixed(with: Tint(hex: 0xF3EAD8), 0.35)) : nil) }; let tag = curve("M 3 -3 L 9 -3 L 9 4 L 6 6.4 L 3 4 Z"), t = d.has(.piping) ? trim : Tint(hex: 0xF3EAD8); fill(tag, t, .trim); line(tag, Pen.ink(for: t), .trim); fill(dot(6, 4, 0.7), Pen.ink(for: t), .trim)
        }
        if ["folded", "towel"].contains(d[.shape]) { printOnTop() }
    }
}
