import CoreGraphics
import Foundation
import Model

/// Makes a drawing from a design, part by part. Like `Pen`, in centimeters of the real thing, but every part has its own paint
/// and every shape knows which part it belongs to.
struct Tailor {
    let d: Design
    var layers: [Layer] = []
    /// Small things are shown larger, so their lines and textures are finer.
    let fine: CGFloat
    static let shadow = Tint(hex: 0x2A1420), light = Tint(hex: 0xFFFAF0)

    init(_ d: Design) { self.d = d; fine = [.upper, .dress, .overall, .trousers, .skirt, .drape].contains(d.family) ? 1 : 0.62 }

    func ink(_ p: Part = .body) -> Tint { Pen.ink(for: d.paint(p).color) }

    mutating func fill(_ p: CGPath, _ t: Tint, _ part: Part?, alpha: Double = 1, clip: CGPath? = nil, coarse: CGFloat = 0) { layers.append(Layer(path: p, tint: t, alpha: alpha, clip: clip, part: part, coarse: coarse)) }
    mutating func line(_ p: CGPath, _ t: Tint, _ part: Part?, width: CGFloat? = nil, alpha: Double = 1, clip: CGPath? = nil, coarse: CGFloat = 0) { layers.append(Layer(path: p, tint: t, alpha: alpha, line: width ?? Pen.width * fine, clip: clip, part: part, coarse: coarse)) }
    /// A seam: a line in the deeper shade of its part.
    mutating func seam(_ s: String, _ part: Part = .body, alpha: Double = 0.75, clip: CGPath? = nil) { line(curve(s), ink(part), part, alpha: alpha, clip: clip) }
    /// A strap or a cord: a line with an edge.
    mutating func cord(_ s: CGPath, _ part: Part, width: CGFloat, tint: Tint? = nil) { let t = tint ?? d.paint(part).color; line(s, Pen.ink(for: t), part, width: width + Pen.width * fine * 1.5); line(s, t, part, width: width) }

    /// Fabric in the paint of its part: color, pattern, texture, a soft fold and the edge.
    mutating func cloth(_ p: CGPath, _ part: Part, folds: Bool = true, turn: CGFloat = 0, edge: Bool = true, paint: Paint? = nil) {
        let k = paint ?? d.paint(part), thin = k.fabric == .sheer ? 0.5 : k.fabric == .lace ? 0.6 : 1.0
        // Fur and teddy have no straight edge.
        let shape = k.fabric == .fur ? p.fluffy(2.6 * fine, 2.4 * fine) : k.fabric == .teddy ? p.fluffy(3.4 * fine, 1.1 * fine) : p
        fill(shape, k.color, part, alpha: thin)
        weave(shape, k, part, turn: turn)
        texture(shape, k, part, turn: turn)
        if folds, thin == 1 { shade(p, k.color, part) }
        if edge { line(shape, Pen.ink(for: k.color), part) }
    }
    /// The side away from the light.
    mutating func shade(_ p: CGPath, _ t: Tint, _ part: Part, amount: Double = 0.09) {
        let b = p.boundingBox, dark = t.lightness < 30
        fill(curve("M \(b.maxX + 2) \(b.minY - 2) L \(b.minX + b.width * 0.72) \(b.minY - 2) C \(b.minX + b.width * 0.6) \(b.minY + b.height * 0.35) \(b.minX + b.width * 0.86) \(b.minY + b.height * 0.6) \(b.minX + b.width * 0.66) \(b.maxY + 2) L \(b.maxX + 2) \(b.maxY + 2) Z"), dark ? Tint(hex: 0x0A0A10) : Self.shadow, part, alpha: dark ? amount * 2 : amount, clip: p)
    }

    // MARK: Patterns

    /// Laid out from the same point for every part, so that stripes meet at the seams.
    private mutating func weave(_ p: CGPath, _ k: Paint, _ part: Part, turn: CGFloat) {
        guard k.weave != .plain else { return }
        let size = CGFloat(min(max(k.size, 0.3), 4)) * (fine < 1 ? 0.55 : 1), angle = (CGFloat(k.angle) + turn) * .pi / 180
        var t = CGAffineTransform(rotationAngle: angle).scaledBy(x: size, y: size)
        let b = p.boundingBox.applying(t.inverted()).insetBy(dx: -9, dy: -9)
        var out = self
        func put(_ c: Tint, _ path: CGPath, alpha: Double = 1) { out.fill(path.copy(using: &t)!, c, part, alpha: alpha, clip: p) }
        func stroke(_ c: Tint, _ path: CGPath, _ w: CGFloat, alpha: Double = 1) { out.line(path.copy(using: &t)!, c, part, width: w * size, alpha: alpha, clip: p) }
        func rows(_ step: CGFloat) -> [(Int, CGFloat)] { let a = Int((b.minY / step).rounded(.down)), z = Int((b.maxY / step).rounded(.up)); return (a...max(a, z)).map { ($0, CGFloat($0) * step) } }
        func columns(_ step: CGFloat) -> [(Int, CGFloat)] { let a = Int((b.minX / step).rounded(.down)), z = Int((b.maxX / step).rounded(.up)); return (a...max(a, z)).map { ($0, CGFloat($0) * step) } }
        /// A grid with every other row moved by half.
        func grid(_ dx: CGFloat, _ dy: CGFloat, _ each: (CGFloat, CGFloat, CGFloat) -> Void) { for (r, y) in rows(dy) { for (c, x) in columns(dx) { each(x + (r % 2 == 0 ? 0 : dx / 2), y, Self.chance(r, c)) } } }
        func across(_ y: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: b.minX, y: y, width: b.width, height: h) }
        func down(_ x: CGFloat, _ w: CGFloat) -> CGRect { CGRect(x: x, y: b.minY, width: w, height: b.height) }
        let one = k.second(0), two = k.second(1), m = CGMutablePath(), n = CGMutablePath(), o = CGMutablePath()
        switch k.weave {
        case .plain: break
        case .stripes: for (_, y) in rows(6) { m.addRect(across(y, 2.8)) }; put(one, m)
        case .breton: for (_, y) in rows(3.4) { m.addRect(across(y, 1)) }; put(one, m)
        case .pinstripes: for (_, x) in columns(4) { m.addRect(down(x + 1.7, 0.6)) }; put(one, m, alpha: 0.85)
        case .gingham: for (_, x) in columns(6) { m.addRect(down(x, 3)) }; for (_, y) in rows(6) { n.addRect(across(y, 3)) }; put(one, m, alpha: 0.5); put(one, n, alpha: 0.5)
        case .tartan:
            for (_, x) in columns(16) { m.addRect(down(x, 5)); m.addRect(down(x + 7, 1.6)); n.addRect(down(x + 12, 0.8)) }; put(one, m, alpha: 0.5)
            let h = CGMutablePath(); for (_, y) in rows(16) { h.addRect(across(y, 5)); h.addRect(across(y + 7, 1.6)); n.addRect(across(y + 12, 0.8)) }; put(one, h, alpha: 0.5); put(two, n, alpha: 0.9)
        case .checks: for (_, x) in columns(9) { m.addRect(down(x, 0.8)) }; for (_, y) in rows(9) { m.addRect(across(y, 0.8)) }; put(one, m)
        case .houndstooth:
            for (r, y) in rows(4) { for (c, x) in columns(4) where (r + c) % 2 == 0 { m.addPath(curve("M 0 0 L 4 0 L 4 4 L 0 4 Z M 0 0 L -2 2 L -2 0.4 L -0.4 -1.2 L 0 -1.2 Z M 4 0 L 6 -2 L 4.4 -2 L 2.8 -0.4 L 2.8 0 Z M 0 4 L 0 2 L -2 4 L -2 4.8 Z M 2 4 L 4 4 L 2 6 L 1.2 6 Z").moved(x, y)) } }; put(one, m)
        case .argyle:
            grid(12, 8) { x, y, _ in (Int((y / 8).rounded()) % 2 == 0 ? m : n).addPath(curve("M 0 -8 L 6 0 L 0 8 L -6 0 Z").moved(x, y)) }; put(one, m, alpha: 0.85); put(two, n, alpha: 0.35)
            grid(12, 8) { x, y, _ in if Int((y / 8).rounded()) % 2 == 0 { o.addPath(curve("M -6 -8 L 6 8 M 6 -8 L -6 8").moved(x, y)) } }; stroke(two, o, 0.5, alpha: 0.9)
        case .chevron: for (_, y) in rows(6) { m.move(to: CGPoint(x: b.minX, y: y)); for (c, x) in columns(4) { m.addLine(to: CGPoint(x: x, y: y + (c % 2 == 0 ? 0 : 4))) } }; stroke(one, m, 2.2)
        case .dots: grid(8, 6) { x, y, _ in m.addPath(dot(x, y, 1.3)) }; put(one, m)
        case .flowers:
            grid(12, 9.6) { x, y, q in bloom(m, x, y, 1.75, 1.35, q * 72); n.addPath(dot(x, y, 0.95)); let a = Double(q) * 72 + 36; o.addPath(curve("M 0 0 Q 2.2 -1.8 4.4 0 Q 2.2 1.6 0 0 Z").turned(CGFloat(a)).moved(x + 2.9 * cos(a * .pi / 180), y + 2.9 * sin(a * .pi / 180))) }
            put(k.more.count > 1 ? two : one.mixed(with: k.color, 0.35), o); put(one, m); put(k.color.mixed(with: Pen.ink(for: k.color), 0.35), n)
        case .bigflowers:
            grid(23, 19) { x, y, q in for g in [50.0, 170, 290] { let a = g + Double(q) * 90; o.addPath(curve("M 0 0 Q 4.6 -4 10 0 Q 4.6 3.6 0 0 Z").turned(CGFloat(a)).moved(x + 4 * cos(a * .pi / 180), y + 4 * sin(a * .pi / 180))) }; bloom(m, x, y, 3.9, 3.1, q * 72); n.addPath(dot(x, y, 1.9)); for i in 0..<5 { let a = (Double(i) * 72 + Double(q) * 72) * .pi / 180; n.addPath(dot(x + cos(a) * 3.1, y + sin(a) * 3.1, 0.5)) } }
            put(two, o); put(one, m); put(two.mixed(with: k.color, 0.3), n)
        case .tropical:
            grid(26, 20) { x, y, q in for i in 0..<5 { o.addPath(curve("M 0 0 Q 5 -3.4 12 -1 Q 6 2 0 0 Z").turned(CGFloat(i) * 32 - 64 + q * 360).moved(x + 6, y + 4)) }; bloom(m, x - 4, y - 2, 3, 2.3, q * 72); n.addPath(dot(x - 4, y - 2, 1.3)) }
            put(one, o, alpha: 0.9); put(two, m); put(one, n)
        case .palms: grid(20, 17) { x, y, q in for a in [-160.0, -125, -90, -55, -20] { m.addPath(curve("M 0 0 Q 4 -2.6 7.4 1 Q 3.6 -0.4 0 0 Z").turned(CGFloat(a)).moved(x, y)) }; n.addPath(curve("M 0 0 C 0.8 3 0.2 6 -0.8 9").moved(x, y)) }; put(one, m); stroke(one, n, 0.9)
        case .leaves: grid(11, 9) { x, y, q in m.addPath(curve("M 0 -4.4 Q 3.6 -1 0 4.4 Q -3.6 -1 0 -4.4 Z").turned(q * 360).moved(x, y)); n.addPath(curve("M 0 -3 L 0 5.6").turned(q * 360).moved(x, y)) }; put(one, m); stroke(k.color.mixed(with: one, 0.4), n, 0.4)
        case .hearts: grid(10, 8) { x, y, q in m.addPath(Self.motif(.heart).scaled(4).turned(q * 30 - 15).moved(x, y)) }; put(one, m)
        case .stars: grid(10, 8) { x, y, q in m.addPath(Self.motif(.star).scaled(4).turned(q * 40 - 20).moved(x, y)) }; put(one, m)
        case .waves: grid(10, 5) { x, y, _ in for r in [4.6, 3, 1.4] as [CGFloat] { m.move(to: CGPoint(x: x - r, y: y)); m.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: .pi, endAngle: 0, clockwise: false) } }; stroke(one, m, 0.7)
        case .nordic:
            for (r, y) in rows(15) { for (_, x) in columns(3) { m.addRect(CGRect(x: x, y: y, width: 1.5, height: 1.5)); m.addRect(CGRect(x: x + 1.5, y: y + 9, width: 1.5, height: 1.5)) }
                for (c, x) in columns(9) { if r % 2 == 0 { for (dx, dy) in [(0, -2), (-1, -1), (1, -1), (-2, 0), (0, 0), (2, 0), (-1, 1), (1, 1), (0, 2)] as [(CGFloat, CGFloat)] { n.addRect(CGRect(x: x + dx * 1.2 + (c % 2 == 0 ? 0 : 0), y: y + 5.2 + dy * 1.2, width: 1.2, height: 1.2)) } } else { for (dx, dy) in [(-2, 1), (-1, 0), (0, -1), (1, 0), (2, 1), (0, 1)] as [(CGFloat, CGFloat)] { n.addRect(CGRect(x: x + dx * 1.2, y: y + 5.2 + dy * 1.2, width: 1.2, height: 1.2)) } } } }
            put(one, m); put(two, n)
        case .aztec:
            for (_, y) in rows(20) { m.addRect(across(y, 1.4)); m.addRect(across(y + 15, 1.4)); for (_, x) in columns(10) { n.addPath(curve("M 0 -5 L 2 -5 L 2 -3 L 4 -3 L 4 -1 L 5 -1 L 5 1 L 4 1 L 4 3 L 2 3 L 2 5 L -2 5 L -2 3 L -4 3 L -4 1 L -5 1 L -5 -1 L -4 -1 L -4 -3 L -2 -3 L -2 -5 Z").scaled(0.9).moved(x, y + 8)); o.addPath(curve("M 0 -2 L 2 0 L 0 2 L -2 0 Z").moved(x, y + 8)) } }
            put(one, m); put(two, n); put(one, o)
        case .leopard: grid(7, 5.4) { x, y, q in let g = q * 300; m.addPath(curve("M 0 0 C 1.2 -1.5 3 -1.3 3.4 0.2 C 3.7 1.7 1.9 2.3 0.9 1.8 C 0 1.6 -0.7 0.9 0 0 Z").turned(g).scaled(0.8 + q * 0.5).moved(x + q * 1.6, y + q * 1.8)); n.addPath(curve("M -0.4 0.8 C -1 -1.6 2 -3 3.6 -1.4 M 4 1.4 C 3.4 3 1.4 3.2 0.4 2.6").turned(g).scaled(0.8 + q * 0.5).moved(x + q * 1.6, y + q * 1.8)) }; if k.more.count > 1 { put(two, m) } else { put(one.mixed(with: k.color, 0.45), m) }; stroke(one, n, 1.1)
        case .zebra: grid(22, 5) { x, y, q in m.addPath(curve("M -11 0 C -6 \(-2.6 - q) -2 2 3 -0.6 C 7 -2.4 9 0 12 -1 C 8 2 5 0.6 2 2 C -3 4 -6 0.4 -11 0 Z").moved(x, y)) }; put(one, m)
        case .camo: grid(19, 13) { x, y, q in m.addPath(Self.blob(q).scaled(7).moved(x, y)); n.addPath(Self.blob(1 - q).scaled(5.4).moved(x + 9, y + 3)) }; put(one, m); put(two, n)
        case .marble: grid(24, 13) { x, y, q in m.addPath(curve("M -12 0 C -6 \(-6 * q) 0 \(5 + q * 3) 6 -1 C 9 -4 12 -2 14 1").moved(x, y)); n.addPath(curve("M -8 4 C -3 2 1 9 8 5").moved(x, y)) }; stroke(one, m, 1.1, alpha: 0.7); stroke(two, n, 0.6, alpha: 0.6)
        case .tiedye:
            let c = CGPoint(x: 0, y: 30 * fine); for (i, r) in stride(from: 100.0, to: 1, by: -7).enumerated() { let ring = CGMutablePath(); for a in stride(from: 0.0, to: 360, by: 12) { let q = CGFloat(r) * (0.9 + 0.2 * Self.chance(i, Int(a))), g = CGFloat(a) * .pi / 180, at = CGPoint(x: c.x + cos(g) * q, y: c.y + sin(g) * q); if a == 0 { ring.move(to: at) } else { ring.addLine(to: at) } }; ring.closeSubpath(); out.fill(ring.scaled(size), [one, k.color, two, k.color][i % 4], part, alpha: 0.72, clip: p) }
        case .fade: let q = p.boundingBox, g = angle, c = CGPoint(x: q.midX, y: q.midY), h = abs(cos(g)) * q.height / 2 + abs(sin(g)) * q.width / 2; out.layers.append(Layer(path: p, tint: k.color, clip: p, part: part, fade: (one, CGPoint(x: c.x + sin(g) * h * 0.8, y: c.y - cos(g) * h * 0.8), CGPoint(x: c.x - sin(g) * h, y: c.y + cos(g) * h))))
        case .halves: let q = p.boundingBox, at = 26 * fine * CGFloat(k.size), y = at > q.minY + 1 && at < q.maxY - 1 || q.maxY > 40 ? 26 * fine : q.midY / CGFloat(k.size); out.fill(CGPath(rect: CGRect(x: -300, y: 0, width: 600, height: 600), transform: nil).turned(angle * 180 / .pi).moved(0, k.angle.truncatingRemainder(dividingBy: 180) == 90 ? 0 : y * CGFloat(k.size)), one, part, clip: p)
        }
        self = out
    }
    private func bloom(_ m: CGMutablePath, _ x: CGFloat, _ y: CGFloat, _ far: CGFloat, _ r: CGFloat, _ turn: CGFloat) { for i in 0..<5 { let a = (CGFloat(i) * 72 + turn) * .pi / 180; m.addPath(dot(x + cos(a) * far, y + sin(a) * far, r)) } }
    /// The same every time, so that a piece never changes by itself.
    static func chance(_ a: Int, _ b: Int) -> CGFloat { var h = UInt32(truncatingIfNeeded: a &* 374_761_393 &+ b &* 668_265_263); h = (h ^ (h >> 13)) &* 1_274_126_177; return CGFloat((h ^ (h >> 16)) % 1000) / 1000 }
    private static func blob(_ q: CGFloat) -> CGPath { curve("M -1 0 C -1 -0.8 -0.3 -0.6 0 -0.8 C 0.6 -1.1 1.2 -0.6 1 0 C 0.9 0.5 1.4 0.6 0.9 0.9 C 0.3 1.1 0.2 0.5 -0.3 0.7 C -0.8 0.9 -1.1 0.6 -1 0 Z").turned(q * 360) }

    // MARK: Fabrics

    private mutating func texture(_ p: CGPath, _ k: Paint, _ part: Part, turn: CGFloat) {
        guard k.fabric != .plain else { return }
        let b = p.boundingBox.insetBy(dx: -3, dy: -3), g = fine, deep = Pen.ink(for: k.color), pale = k.color.mixed(with: Self.light, 0.55), m = CGMutablePath(), n = CGMutablePath()
        func rows(_ s: CGFloat) -> StrideTo<CGFloat> { let s = s * g; return stride(from: (b.minY / s).rounded(.down) * s, to: b.maxY, by: s) }
        func columns(_ s: CGFloat) -> StrideTo<CGFloat> { let s = s * g; return stride(from: (b.minX / s).rounded(.down) * s, to: b.maxX, by: s) }
        func at(_ m: CGMutablePath, _ x: CGFloat, _ y: CGFloat, _ x2: CGFloat, _ y2: CGFloat) { m.move(to: CGPoint(x: x, y: y)); m.addLine(to: CGPoint(x: x2, y: y2)) }
        func speckle(_ m: CGMutablePath, _ step: CGFloat, _ each: (CGFloat, CGFloat, CGFloat) -> Void) { for (r, y) in rows(step).enumerated() { for (c, x) in columns(step).enumerated() { let q = Self.chance(r + 7, c), v = Self.chance(c, r + 31); each(x + q * step * g, y + v * step * g, q) } } }
        /// Long soft shapes where the light falls.
        func sheen(_ strength: Double) {
            // Short and swaying, never from top to bottom, or it would look like stripes.
            for (x, w, from, to) in [(0.15, 0.09, 0.08, 0.62), (0.44, 0.06, 0.3, 0.92), (0.33, 0.03, 0.04, 0.4), (0.82, 0.04, 0.45, 0.95)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
                let x = b.minX + b.width * x, w = min(b.width * w, 5 * g), a = b.minY + b.height * from, z = b.minY + b.height * to, h = z - a
                m.addPath(curve("M \(x) \(a) C \(x + w * 1.6) \(a + h * 0.3) \(x - w * 1.2) \(a + h * 0.65) \(x + w * 0.3) \(z) C \(x + w * 0.5) \(a + h * 0.65) \(x + w * 2.8) \(a + h * 0.3) \(x) \(a) Z"))
            }
            fill(m, Self.light, part, alpha: k.color.lightness < 30 ? strength * 0.8 : strength, clip: p)
        }
        switch k.fabric {
        case .plain, .sheer: break
        case .denim: for x in stride(from: b.minX - b.height * 0.6, to: b.maxX, by: 1.1 * g) { at(m, x, b.maxY, x + b.height * 0.6, b.minY) }; line(m, pale, part, width: 0.32 * g, alpha: 0.42, clip: p, coarse: 5 / g)
        case .leather: sheen(0.2)
        case .suede: speckle(m, 1.6) { x, y, q in m.addPath(dot(x, y, 0.28 * g)) }; fill(m, deep, part, alpha: 0.24, clip: p, coarse: 4 / g)
        case .silk: sheen(0.24)
        case .satin: sheen(0.4)
        case .velvet: line(p, Self.shadow, part, width: 7 * g, alpha: 0.12, clip: p); line(p, Self.shadow, part, width: 3.4 * g, alpha: 0.14, clip: p); sheen(0.08)
        case .knit:
            for (r, y) in rows(2.3).enumerated() { for x in columns(2.4) { let x = x + (r % 2 == 0 ? 0 : 1.2 * g); m.move(to: CGPoint(x: x - 0.75 * g, y: y)); m.addLine(to: CGPoint(x: x, y: y + 1.25 * g)); m.addLine(to: CGPoint(x: x + 0.75 * g, y: y)) } }; line(m, deep, part, width: 0.42 * g, alpha: 0.42, clip: p, coarse: 3.2 / g)
        case .cable:
            for x in columns(12) { for y in rows(7) { n.addPath(curve("M -1.9 0 C -1.9 3.4 1.9 3.6 1.9 7 M 1.9 0 C 1.9 1.7 1.1 2.6 0.5 3.1 M -0.5 3.9 C -1.1 4.4 -1.9 5.4 -1.9 7").scaled(g).moved(x, y)) }; at(m, x + 4.7 * g, b.minY, x + 4.7 * g, b.maxY); at(m, x + 7.3 * g, b.minY, x + 7.3 * g, b.maxY) }
            line(n, deep, part, width: 0.7 * g, alpha: 0.75, clip: p); line(m, deep, part, width: 0.6 * g, alpha: 0.4, clip: p)
        case .ribbed: for x in columns(1.9) { at(m, x, b.minY, x, b.maxY) }; line(m, deep, part, width: 0.45 * g, alpha: 0.42, clip: p, coarse: 3 / g)
        case .corduroy: for x in columns(1.7) { at(m, x, b.minY, x, b.maxY); at(n, x + 0.7 * g, b.minY, x + 0.7 * g, b.maxY) }; line(m, deep, part, width: 0.5 * g, alpha: 0.5, clip: p, coarse: 3 / g); line(n, pale, part, width: 0.4 * g, alpha: 0.35, clip: p, coarse: 5 / g)
        case .wool: speckle(m, 3) { x, y, q in at(m, x, y, x + 0.9 * g * cos(q * 6), y + 0.9 * g * sin(q * 6)) }; line(m, deep, part, width: 0.3 * g, alpha: 0.32, clip: p, coarse: 4 / g)
        case .tweed: speckle(m, 1.7) { x, y, q in at(q > 0.5 ? m : n, x, y, x + 0.8 * g * cos(q * 6), y + 0.8 * g * sin(q * 6)) }; line(m, deep, part, width: 0.45 * g, alpha: 0.7, clip: p, coarse: 2.5 / g); line(n, pale, part, width: 0.45 * g, alpha: 0.8, clip: p, coarse: 2.5 / g)
        case .fleece: speckle(m, 3) { x, y, q in m.addPath(dot(x, y, (0.35 + q * 0.3) * g)) }; fill(m, deep, part, alpha: 0.2, clip: p, coarse: 3 / g)
        case .teddy: speckle(m, 3.6) { x, y, q in m.addPath(curve("M -1.2 0.4 C -1.4 -1.4 1.2 -1.6 1.2 0 C 1.2 0.9 0 0.9 -0.1 0.2").turned(q * 360).scaled(g).moved(x, y)) }; line(m, deep, part, width: 0.4 * g, alpha: 0.38, clip: p, coarse: 2.5 / g)
        case .fur: speckle(m, 2.6) { x, y, q in m.addPath(curve("M 0 0 Q 0.4 1.6 \(q * 1.6 - 0.8) 3").scaled(g).moved(x, y)) }; line(m, deep, part, width: 0.4 * g, alpha: 0.45, clip: p)
        case .linen: speckle(m, 2.2) { x, y, q in if q > 0.5 { at(m, x, y, x + 2.4 * g, y) } else { at(m, x, y, x, y + 2.4 * g) } }; line(m, deep, part, width: 0.26 * g, alpha: 0.34, clip: p, coarse: 4 / g)
        case .canvas: for x in columns(1.2) { at(m, x, b.minY, x, b.maxY) }; for y in rows(1.2) { at(m, b.minX, y, b.maxX, y) }; line(m, deep, part, width: 0.22 * g, alpha: 0.2, clip: p, coarse: 6 / g)
        case .mesh: for (r, y) in rows(1.4).enumerated() { for x in columns(1.6) { m.addPath(dot(x + (r % 2 == 0 ? 0 : 0.8 * g), y, 0.3 * g)) } }; fill(m, deep, part, alpha: 0.34, clip: p, coarse: 4 / g)
        case .puffer:
            // Down gathers between the seams: light above, shade below.
            let step = max(min(b.height / 4, 9), 5) * (fine < 1 ? 0.7 : 1); var y = b.minY + 3 + step
            while y < b.maxY + step { n.addPath(curve("M \(b.minX) \(y - step * 0.78) C \(b.midX - b.width * 0.2) \(y - step * 0.62) \(b.midX + b.width * 0.2) \(y - step * 0.62) \(b.maxX) \(y - step * 0.78) L \(b.maxX) \(y - step * 0.5) C \(b.midX + b.width * 0.2) \(y - step * 0.3) \(b.midX - b.width * 0.2) \(y - step * 0.3) \(b.minX) \(y - step * 0.5) Z")); m.addPath(curve("M \(b.minX) \(y) C \(b.midX - b.width * 0.2) \(y + 1.6) \(b.midX + b.width * 0.2) \(y + 1.6) \(b.maxX) \(y)")); y += step }
            let t = turn == 0 ? 0 : turn * 4, c = CGPoint(x: b.midX, y: b.midY); fill(n.turned(t, around: c), Self.light, part, alpha: k.color.lightness < 30 ? 0.08 : 0.16, clip: p); line(m.turned(t, around: c), deep, part, width: 2.2 * g, alpha: 0.2, clip: p); line(m.turned(t, around: c), deep, part, alpha: 0.85, clip: p)
        case .quilt: let s: CGFloat = 5.4 * g; for x in stride(from: ((b.minX - b.height) / s).rounded(.down) * s, to: b.maxX + b.height, by: s) { at(m, x, b.minY, x + b.height, b.maxY); at(m, x, b.minY, x - b.height, b.maxY) }; line(m.moved(0.5 * g, 0.5 * g), Self.light, part, width: 0.6 * g, alpha: 0.3, clip: p); line(m, deep, part, width: 0.55 * g, alpha: 0.7, clip: p)
        case .lace:
            for (r, y) in rows(5).enumerated() { for x in columns(6) { let x = x + (r % 2 == 0 ? 0 : 3 * g); bloom(m, x, y, 1.1 * g, 0.75 * g, 0); m.addPath(dot(x + 3 * g, y, 0.4 * g)); n.addPath(curve("M -3 0 Q -1.5 -2.4 0 -2.5 Q 1.5 -2.4 3 0").scaled(g).moved(x, y)) } }; line(n, deep, part, width: 0.3 * g, alpha: 0.4, clip: p); fill(m, k.color.mixed(with: Self.light, 0.5), part, alpha: 0.9, clip: p); line(m, deep, part, width: 0.24 * g, alpha: 0.45, clip: p)
        case .sequins: for (r, y) in rows(1.9).enumerated() { for (c, x) in columns(2.1).enumerated() { let q = Self.chance(r, c); (q > 0.72 ? m : n).addPath(dot(x + (r % 2 == 0 ? 0 : 1.05 * g), y, 0.95 * g)) } }; line(n, deep, part, width: 0.26 * g, alpha: 0.55, clip: p); fill(m, Self.light, part, alpha: 0.6, clip: p)
        case .straw: for (r, y) in rows(2).enumerated() { for (c, x) in columns(3.4).enumerated() { if (r + c) % 2 == 0 { at(m, x, y, x + 2.4 * g, y + 1.2 * g) } else { at(m, x, y + 1.2 * g, x + 2.4 * g, y) } } }; line(m, deep, part, width: 0.5 * g, alpha: 0.6, clip: p, coarse: 1.4 / g)
        }
    }

    // MARK: Prints

    /// Within a square of one, its middle at 0.
    static func motif(_ m: Motif) -> CGPath {
        switch m {
        case .heart: curve("M 0 0.45 C -0.75 -0.05 -0.5 -0.5 -0.22 -0.45 C -0.08 -0.43 0 -0.3 0 -0.22 C 0 -0.3 0.08 -0.43 0.22 -0.45 C 0.5 -0.5 0.75 -0.05 0 0.45 Z")
        case .star: { let p = CGMutablePath(); for i in 0..<10 { let a = CGFloat(i) * .pi / 5 - .pi / 2, r: CGFloat = i % 2 == 0 ? 0.52 : 0.22, q = CGPoint(x: cos(a) * r, y: sin(a) * r); if i == 0 { p.move(to: q) } else { p.addLine(to: q) } }; p.closeSubpath(); return p }()
        case .circle: dot(0, 0, 0.48); case .square: box(-0.46, -0.46, 0.92, 0.92, 0.04); case .triangle: curve("M 0 -0.46 L 0.52 0.44 L -0.52 0.44 Z")
        case .bolt: curve("M 0.12 -0.5 L -0.3 0.08 L -0.04 0.08 L -0.12 0.5 L 0.32 -0.12 L 0.05 -0.12 Z"); case .moon: curve("M 0.14 -0.48 C -0.2 -0.3 -0.2 0.3 0.14 0.48 C -0.5 0.5 -0.6 -0.4 0.14 -0.48 Z").moved(0.14, 0)
        case .sun: { let p = CGMutablePath(); p.addPath(dot(0, 0, 0.24)); for i in 0..<8 { p.addPath(curve("M 0 -0.32 L 0.07 -0.32 L 0 -0.52 L -0.07 -0.32 Z").turned(CGFloat(i) * 45)) }; return p }()
        case .flower: { let p = CGMutablePath(); for i in 0..<6 { let a = CGFloat(i) * .pi / 3; p.addPath(dot(cos(a) * 0.3, sin(a) * 0.3, 0.2)) }; return p }()
        case .leaf: curve("M -0.4 0.45 C -0.5 -0.2 -0.05 -0.5 0.45 -0.45 C 0.5 0.1 0.2 0.45 -0.24 0.34 L -0.36 0.5 Z"); case .cloud: curve("M -0.36 0.28 C -0.6 0.26 -0.6 -0.08 -0.34 -0.08 C -0.3 -0.36 0.06 -0.4 0.16 -0.18 C 0.4 -0.26 0.5 0 0.42 0.08 C 0.58 0.12 0.52 0.3 0.36 0.28 Z")
        case .smile: dot(0, 0, 0.48); case .cat: curve("M -0.42 -0.5 L -0.2 -0.32 C -0.08 -0.36 0.08 -0.36 0.2 -0.32 L 0.42 -0.5 C 0.5 -0.2 0.5 0.1 0.36 0.28 C 0.2 0.46 -0.2 0.46 -0.36 0.28 C -0.5 0.1 -0.5 -0.2 -0.42 -0.5 Z")
        case .fish: curve("M -0.5 0 C -0.3 -0.32 0.1 -0.3 0.26 -0.02 L 0.5 -0.24 L 0.5 0.24 L 0.26 0.02 C 0.1 0.3 -0.3 0.32 -0.5 0 Z"); case .bird: curve("M -0.5 0.3 L -0.2 0.06 C -0.24 -0.3 0.1 -0.44 0.28 -0.3 L 0.48 -0.22 L 0.3 -0.12 C 0.36 0.24 0 0.4 -0.24 0.26 Z")
        case .mushroom: curve("M -0.48 0.02 C -0.44 -0.6 0.44 -0.6 0.48 0.02 L 0.16 0.04 C 0.14 0.2 0.18 0.34 0.2 0.44 L -0.2 0.44 C -0.18 0.34 -0.14 0.2 -0.16 0.04 Z"); case .cherry: dot(-0.24, 0.26, 0.2) + dot(0.22, 0.2, 0.2) + curve("M -0.24 0.08 C -0.18 -0.2 0 -0.4 0.12 -0.48 L 0.16 -0.44 C 0.2 -0.2 0.24 -0.1 0.24 0.02 L 0.19 0.02 C 0.18 -0.14 0.14 -0.26 0.1 -0.36 C 0 -0.24 -0.14 -0.1 -0.19 0.08 Z")
        case .wave: curve("M -0.5 0.3 C -0.36 -0.4 0.2 -0.5 0.36 -0.12 C 0.2 -0.2 0.04 -0.08 0.1 0.08 C 0.18 0.24 0.36 0.26 0.5 0.2 L 0.5 0.36 L -0.5 0.36 Z"); case .mountain: curve("M -0.5 0.36 L -0.12 -0.34 L 0.06 -0.02 L 0.2 -0.2 L 0.5 0.36 Z")
        case .crown: curve("M -0.46 0.34 L -0.5 -0.26 L -0.22 0 L 0 -0.4 L 0.22 0 L 0.5 -0.26 L 0.46 0.34 Z")
        }
    }
    static func path(_ p: Print) -> CGPath {
        let s = CGFloat(p.size), q: CGPath = switch p.what {
        case .shape(let m): motif(m).scaled(s)
        case .text(let t, let l): Lettering.path(t, l, height: s)
        case .lines(let all): {
            // Bends from one middle to the next, so a finger's line has no corners.
            let m = CGMutablePath()
            for l in all { let q = stride(from: 0, to: l.count - 1, by: 2).map { CGPoint(x: l[$0] * s, y: l[$0 + 1] * s) }; guard let first = q.first, let last = q.last else { continue }
                m.move(to: first); for (a, b) in zip(q.dropFirst(), q.dropFirst(2)) { m.addQuadCurve(to: CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2), control: a) }; m.addLine(to: last) }
            return m
        }()
        }
        return q.turned(CGFloat(p.angle)).moved(CGFloat(p.x), CGFloat(p.y))
    }
    mutating func print(on clip: CGPath, _ part: Part = .body) {
        for p in d.prints {
            let q = Self.path(p)
            if case .lines = p.what { line(q, p.color, part, width: max(CGFloat(p.size) * 0.05, 0.5), clip: clip); continue }
            fill(q, p.color, part, clip: clip)
            // A face needs its eyes.
            let back = d.paint(part).color, s = CGFloat(p.size)
            func on(_ x: CGPath, _ w: CGFloat? = nil) { let y = x.scaled(s).turned(CGFloat(p.angle)).moved(CGFloat(p.x), CGFloat(p.y)); if let w { line(y, back, part, width: w * s, clip: clip) } else { fill(y, back, part, clip: clip) } }
            if case .shape(.smile) = p.what { on(dot(-0.16, -0.12, 0.055) + dot(0.16, -0.12, 0.055)); on(curve("M -0.24 0.1 C -0.14 0.28 0.14 0.28 0.24 0.1"), 0.06) }
            if case .shape(.cat) = p.what { on(dot(-0.17, -0.02, 0.05) + dot(0.17, -0.02, 0.05)); on(curve("M 0 0.1 L 0 0.16 M -0.1 0.2 C -0.05 0.26 0 0.24 0 0.16 C 0 0.24 0.05 0.26 0.1 0.2"), 0.03) }
            if case .shape(.flower) = p.what { on(dot(0, 0, 0.13)) }; if case .shape(.mushroom) = p.what { on(dot(-0.18, -0.2, 0.07) + dot(0.1, -0.28, 0.06) + dot(0.24, -0.1, 0.05)) }; if case .shape(.fish) = p.what { on(dot(-0.28, -0.05, 0.035)) }; if case .shape(.bird) = p.what { on(dot(0.2, -0.2, 0.035)) }
        }
    }
}
