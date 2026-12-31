import CoreGraphics
import Foundation
import Model

/// One painted shape of a drawing. Everything is in centimeters of the real thing, with 0 in the middle and y going down,
/// so a coat is longer than a t-shirt without anybody deciding it.
public struct Layer: @unchecked Sendable {
    public var path: CGPath
    public var tint: Tint
    public var alpha: Double = 1
    /// nil fills it. A number is the width of a line.
    public var line: CGFloat?
    /// Only what falls inside this is painted.
    public var clip: CGPath?
    /// What a touch on it means, in drawings from the editor.
    public var part: Part?
    /// Fine texture that would only be noise below so many pixels for each centimeter.
    public var coarse: CGFloat = 0
    /// Runs into this color along the way, for fabric that fades.
    public var fade: (to: Tint, from: CGPoint, end: CGPoint)?
    /// Belongs to a sleeve, which moves with the shoulder and its own end when somebody pulls.
    var isArm = false
}
extension Layer {
    init(path: CGPath, tint: Tint, line: CGFloat) { self.init(path: path, tint: tint, alpha: 1, line: line, clip: nil) }
}

public struct Sketch: Sendable {
    public var layers: [Layer]
    /// The space the piece itself takes.
    public var box: CGRect
    /// Where the hanger holds it. Things that stand on a shelf have none.
    public var hook: CGPoint?
    public init(layers: [Layer], box: CGRect, hook: CGPoint? = nil) { self.layers = layers; self.box = box; self.hook = hook }

    /// Paints it so that `box` fills `rect` as far as it fits, in the middle.
    public func draw(in c: CGContext, rect: CGRect) {
        let s = min(rect.width / box.width, rect.height / box.height)
        c.saveGState(); defer { c.restoreGState() }
        c.translateBy(x: rect.midX - box.midX * s, y: rect.midY - box.midY * s); c.scaleBy(x: s, y: s)
        paint(in: c)
    }
    /// Paints it in centimeters, wherever the context is.
    public func paint(in c: CGContext) {
        c.setLineCap(.round); c.setLineJoin(.round)
        let pixels = (c.ctm.a * c.ctm.a + c.ctm.b * c.ctm.b).squareRoot()
        for l in layers where l.coarse <= pixels {
            c.saveGState()
            if let clip = l.clip { c.addPath(clip); c.clip() }
            let color = CGColor(srgbRed: l.tint.red, green: l.tint.green, blue: l.tint.blue, alpha: l.alpha)
            c.addPath(l.path)
            if let f = l.fade {
                let end = CGColor(srgbRed: f.to.red, green: f.to.green, blue: f.to.blue, alpha: l.alpha)
                c.clip(); c.drawLinearGradient(CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: [color, end] as CFArray, locations: nil)!, start: f.from, end: f.end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            } else if let w = l.line { c.setStrokeColor(color); c.setLineWidth(w); c.strokePath() } else { c.setFillColor(color); c.fillPath() }
            c.restoreGState()
        }
    }
}

/// Reads a path written like in SVG, with M L C Q Z and absolute numbers.
func curve(_ text: String) -> CGPath {
    let p = CGMutablePath()
    for (op, n) in steps(text) {
        func at(_ i: Int) -> CGPoint { CGPoint(x: n[i], y: n[i + 1]) }
        switch op {
        case "M": p.move(to: at(0)); for i in stride(from: 2, to: n.count, by: 2) { p.addLine(to: at(i)) }
        case "L": for i in stride(from: 0, to: n.count, by: 2) { p.addLine(to: at(i)) }
        case "C": for i in stride(from: 0, to: n.count, by: 6) { p.addCurve(to: at(i + 4), control1: at(i), control2: at(i + 2)) }
        case "Q": for i in stride(from: 0, to: n.count, by: 4) { p.addQuadCurve(to: at(i + 2), control: at(i)) }
        case "Z": p.closeSubpath()
        default: assertionFailure("\(op) in a path")
        }
    }
    return p
}
private func steps(_ text: String) -> [(Character, [CGFloat])] {
    var out: [(Character, [CGFloat])] = [], number = ""
    func end() { if let v = Double(number) { out[out.count - 1].1.append(v) }; number = "" }
    // The e belongs to a number that is nearly nothing, like 5e-16.
    for ch in text { if ch.isLetter, ch != "e" { if !out.isEmpty { end() }; out.append((ch, [])) } else if ch == " " || ch == "," { end() } else { number.append(ch) } }
    if !out.isEmpty { end() }
    return out
}

extension CGPath {
    func moved(_ x: CGFloat, _ y: CGFloat) -> CGPath { var t = CGAffineTransform(translationX: x, y: y); return copy(using: &t)! }
    func turned(_ degrees: CGFloat, around p: CGPoint = .zero) -> CGPath { var t = CGAffineTransform(translationX: p.x, y: p.y).rotated(by: degrees * .pi / 180).translatedBy(x: -p.x, y: -p.y); return copy(using: &t)! }
    func scaled(_ s: CGFloat) -> CGPath { var t = CGAffineTransform(scaleX: s, y: s); return copy(using: &t)! }
    /// The other side.
    var flipped: CGPath { var t = CGAffineTransform(scaleX: -1, y: 1); return copy(using: &t)! }
    static func + (a: CGPath, b: CGPath) -> CGPath { let m = CGMutablePath(); m.addPath(a); m.addPath(b); return m }
}

/// Half an outline, from the middle at the top to the middle at the bottom, drawn on the right and mirrored.
func both(_ right: String, left: String? = nil) -> CGPath {
    // The left side may have an outline of its own, also written as if it were on the right.
    let half = steps(left ?? right)
    let p = curve(right).mutableCopy()!
    // Back up along the left side, every step reversed.
    var points: [[CGPoint]] = [], now = CGPoint.zero
    for (op, n) in half {
        func at(_ i: Int) -> CGPoint { CGPoint(x: n[i], y: n[i + 1]) }
        switch op {
        case "M": now = at(0); for i in stride(from: 2, to: n.count, by: 2) { points.append([now, at(i)]); now = at(i) }
        case "L": for i in stride(from: 0, to: n.count, by: 2) { points.append([now, at(i)]); now = at(i) }
        case "C": for i in stride(from: 0, to: n.count, by: 6) { points.append([now, at(i), at(i + 2), at(i + 4)]); now = at(i + 4) }
        case "Q": for i in stride(from: 0, to: n.count, by: 4) { points.append([now, at(i), at(i + 2)]); now = at(i + 2) }
        default: break
        }
    }
    func m(_ q: CGPoint) -> CGPoint { CGPoint(x: -q.x, y: q.y) }
    if now.x != 0 || left != nil { p.addLine(to: m(now)) }
    for s in points.reversed() {
        switch s.count { case 2: p.addLine(to: m(s[0])); case 3: p.addQuadCurve(to: m(s[0]), control: m(s[1])); default: p.addCurve(to: m(s[0]), control1: m(s[2]), control2: m(s[1])) }
    }
    p.closeSubpath()
    return p
}
func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> CGPath { CGPath(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2), transform: nil) }
func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 0) -> CGPath { let r = min(r, w / 2, h / 2); return CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil) }

/// Collects the layers of one piece in its own colors.
struct Pen {
    /// Every outline and seam has this one width. Only things that are a line themselves, like a strap, are thicker.
    static let width: CGFloat = 0.8
    var layers: [Layer] = []
    /// Small things are shown larger, so their lines are thinner.
    var fine: CGFloat = 1
    /// Where two colors meet, when it isn't somewhere in the middle of each part.
    var meets: CGFloat?
    let main: Tint, second: Tint, pattern: Pattern
    /// Seams and edges: a deeper shade of the fabric, or a lighter one when it is nearly black.
    let ink: Tint
    let inside: Tint

    init(main: Tint, second: Tint, pattern: Pattern) {
        self.main = main; self.second = second; self.pattern = pattern
        ink = Self.ink(for: main); inside = main.mixed(with: Tint(hex: 0x2A1A14), 0.34)
    }
    static func ink(for t: Tint) -> Tint {
        let l = t.lightness
        if l < 30 { return t.mixed(with: Tint(hex: 0xF3E6D0), 0.4) }
        return t.mixed(with: Tint(hex: 0x35201A), l > 82 ? 0.46 : 0.5)
    }

    mutating func fill(_ p: CGPath, _ t: Tint? = nil, alpha: Double = 1, clip: CGPath? = nil) { layers.append(Layer(path: p, tint: t ?? main, alpha: alpha, clip: clip)) }
    mutating func line(_ p: CGPath, _ t: Tint? = nil, width: CGFloat = Pen.width, alpha: Double = 1, clip: CGPath? = nil) { layers.append(Layer(path: p, tint: t ?? ink, alpha: alpha, line: width <= 1 ? Pen.width * fine : width, clip: clip)) }
    mutating func line(_ s: String, _ t: Tint? = nil, width: CGFloat = Pen.width, alpha: Double = 1, clip: CGPath? = nil) { line(curve(s), t, width: width, alpha: alpha, clip: clip) }
    /// A piece of fabric: its color, its pattern, a soft fold on one side and its edge.
    mutating func cloth(_ p: CGPath, _ t: Tint? = nil, folds: Bool = true, patterned: Bool = true, turn: CGFloat = 0) {
        fill(p, t)
        if patterned, t == nil { weave(p, turn: turn) }
        if folds { shade(p) }
        line(p, t.map(Self.ink))
    }
    /// The side away from the light.
    mutating func shade(_ p: CGPath, amount: Double = 0.09) {
        let b = p.boundingBox
        let s = curve("M \(b.maxX + 2) \(b.minY - 2) L \(b.minX + b.width * 0.72) \(b.minY - 2) C \(b.minX + b.width * 0.6) \(b.minY + b.height * 0.35) \(b.minX + b.width * 0.86) \(b.minY + b.height * 0.6) \(b.minX + b.width * 0.66) \(b.maxY + 2) L \(b.maxX + 2) \(b.maxY + 2) Z")
        fill(s, Tint(hex: main.lightness < 30 ? 0x0A0A10 : 0x2A1420), alpha: main.lightness < 30 ? amount * 2 : amount, clip: p)
    }

    // MARK: Patterns

    mutating func weave(_ p: CGPath, turn: CGFloat = 0) {
        // Laid out from the same corner for every part, so stripes meet at the seams.
        let b = p.boundingBox.insetBy(dx: -8, dy: -8), x0 = (b.minX / 48).rounded(.down) * 48, y0 = (b.minY / 48).rounded(.down) * 48
        let m = CGMutablePath(), more = CGMutablePath()
        func put(_ t: Tint, _ path: CGPath, alpha: Double = 1) { fill(turn == 0 ? path : path.turned(turn, around: CGPoint(x: b.midX, y: b.midY)), t, alpha: alpha, clip: p) }
        let far = turn == 0 ? 0 : max(b.width, b.height)
        switch pattern {
        case .plain: break
        case .stripes: for y in stride(from: y0 - far, to: b.maxY + far, by: 6) { m.addRect(CGRect(x: b.minX - far, y: y, width: b.width + far * 2, height: 2.6)) }; put(second, m)
        case .pinstripes: for x in stride(from: x0, to: b.maxX, by: 4) { m.addRect(CGRect(x: x + 1.7, y: b.minY, width: 0.6, height: b.height)) }; put(second, m, alpha: 0.85)
        case .checks:
            for x in stride(from: x0, to: b.maxX, by: 8) { m.addRect(CGRect(x: x + 2, y: b.minY, width: 4, height: b.height)) }
            for y in stride(from: y0, to: b.maxY, by: 8) { more.addRect(CGRect(x: b.minX, y: y + 2, width: b.width, height: 4)) }
            put(second, m, alpha: 0.5); put(second, more, alpha: 0.5)
        case .dots:
            for (r, y) in stride(from: y0, to: b.maxY, by: 6).enumerated() { for x in stride(from: x0, to: b.maxX, by: 8) { m.addPath(dot(x + (r % 2 == 0 ? 0 : 4), y, 1.25)) } }
            put(second, m)
        case .flowers:
            let leaves = CGMutablePath()
            for (r, y) in stride(from: y0, to: b.maxY, by: 9.6).enumerated() { for (k, x) in stride(from: x0, to: b.maxX, by: 12).enumerated() {
                let c = CGPoint(x: x + (r % 2 == 0 ? 0 : 6), y: y), turn = Double((r * 37 + k * 53) % 72)
                for n in 0..<5 { let a = (Double(n) * 72 + turn) * .pi / 180; m.addPath(dot(c.x + cos(a) * 1.75, c.y + sin(a) * 1.75, 1.35)) }
                more.addPath(dot(c.x, c.y, 0.95))
                leaves.addPath(curve("M 0 0 Q 2.2 -1.8 4.4 0 Q 2.2 1.6 0 0 Z").turned(CGFloat(turn) + 36).moved(c.x + 2.9 * cos((turn + 36) * .pi / 180), c.y + 2.9 * sin((turn + 36) * .pi / 180)))
            } }
            put(second.mixed(with: main, 0.35), leaves); put(second, m); put(main.mixed(with: ink, 0.35), more)
        case .blocks: put(second, CGPath(rect: CGRect(x: b.minX, y: meets ?? 0.44 * p.boundingBox.height + p.boundingBox.minY, width: b.width, height: b.height), transform: nil))
        case .knit:
            for x in stride(from: x0, to: b.maxX, by: 12) {
                for y in stride(from: y0, to: b.maxY, by: 7) { more.addPath(curve("M \(x - 1.9) \(y) C \(x - 1.9) \(y + 3.4) \(x + 1.9) \(y + 3.6) \(x + 1.9) \(y + 7) M \(x + 1.9) \(y) C \(x + 1.9) \(y + 1.7) \(x + 1.1) \(y + 2.6) \(x + 0.5) \(y + 3.1) M \(x - 0.5) \(y + 3.9) C \(x - 1.1) \(y + 4.4) \(x - 1.9) \(y + 5.4) \(x - 1.9) \(y + 7)")) }
                m.addPath(curve("M \(x + 4.7) \(b.minY) L \(x + 4.7) \(b.maxY) M \(x + 7.3) \(b.minY) L \(x + 7.3) \(b.maxY)"))
            }
            line(more, width: 0.7, alpha: 0.75, clip: p); line(m, width: 0.6, alpha: 0.4, clip: p)
        case .animal:
            for (r, y) in stride(from: y0, to: b.maxY, by: 5.4).enumerated() { for (k, x) in stride(from: x0, to: b.maxX, by: 6.8).enumerated() {
                let q = CGFloat((r * 5 + k * 3) % 7) / 7
                m.addPath(curve("M 0 0 C 1.2 -1.5 3 -1.3 3.4 0.2 C 3.7 1.7 1.9 2.3 0.9 1.8 C 0 1.6 -0.7 0.9 0 0 Z").turned(q * 300).scaled(0.75 + q * 0.4).moved(x + (r % 2 == 0 ? 0 : 3.4) + q * 1.6, y + q * 1.8))
            } }
            put(second, m)
        }
    }

    var sketch: Sketch { sketch(hook: nil) }
    func sketch(hook: CGPoint?) -> Sketch { Self.sketch(layers, hook: hook) }
    static func sketch(_ layers: [Layer], hook: CGPoint?) -> Sketch {
        var b = CGRect.null
        for l in layers { let own = l.path.boundingBox.insetBy(dx: -(l.line ?? 0) / 2, dy: -(l.line ?? 0) / 2); b = b.union(l.clip.map { own.intersection($0.boundingBox) } ?? own) }
        return Sketch(layers: layers, box: b.insetBy(dx: -Pen.width / 2, dy: -Pen.width / 2), hook: hook)
    }
}
