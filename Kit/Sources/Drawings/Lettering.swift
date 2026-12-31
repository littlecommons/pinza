import CoreGraphics
import CoreText
import Foundation
import Model

/// Letters as shapes, in typefaces that every iPhone and Mac has.
enum Lettering {
    static func path(_ text: String, _ style: Print.Letters, height: CGFloat) -> CGPath {
        let name = switch style { case .plain: "HelveticaNeue-Bold"; case .serif: "Georgia-Bold"; case .round: "ArialRoundedMTBold"; case .sport: "DINCondensed-Bold"; case .typed: "AmericanTypewriter-Bold"; case .hand: "SnellRoundhand-Bold" }
        let font = CTFontCreateWithName(name as CFString, 100, nil), out = CGMutablePath(); var y: CGFloat = 0
        for row in text.split(separator: "\n", omittingEmptySubsequences: false).prefix(6) {
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: String(row), attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font])), one = CGMutablePath()
            for run in CTLineGetGlyphRuns(line) as! [CTRun] {
                let n = CTRunGetGlyphCount(run); var glyphs = [CGGlyph](repeating: 0, count: n), spots = [CGPoint](repeating: .zero, count: n); CTRunGetGlyphs(run, CFRange(location: 0, length: 0), &glyphs); CTRunGetPositions(run, CFRange(location: 0, length: 0), &spots)
                // Letters the typeface doesn't have come from another one.
                let own = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName as String].map { $0 as! CTFont } ?? font
                for i in 0..<n { var t = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: spots[i].x, ty: 0); if let g = CTFontCreatePathForGlyph(own, glyphs[i], &t) { one.addPath(g) } }
            }
            if !one.isEmpty { out.addPath(one.moved(-one.boundingBox.midX, y)) }; y += 100
        }
        guard !out.isEmpty else { return out }
        // As tall as a capital letter for each row, whatever the letters are, so that it doesn't jump while somebody types.
        let cap = CTFontGetCapHeight(font), rows = y / 100, all = cap + 100 * (rows - 1), s = height / all
        return out.moved(0, cap - all / 2).scaled(s)
    }
}

extension CGPath {
    /// An edge of tufts, for fur and frills.
    func fluffy(_ step: CGFloat, _ out: CGFloat) -> CGPath {
        let m = CGMutablePath()
        for ring in rings(step) where ring.count > 2 {
            m.move(to: ring[0]); for i in ring.indices { let a = ring[i], b = ring[(i + 1) % ring.count], dx = b.x - a.x, dy = b.y - a.y, l = max(hypot(dx, dy), 0.001), sign: CGFloat = Self.isClockwise(ring) ? 1 : -1, o = out * (0.7 + 0.6 * Tailor.chance(i, 3)); m.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2 + dy / l * o * sign * 1.4, y: (a.y + b.y) / 2 - dx / l * o * sign * 1.4)) }
            m.closeSubpath()
        }
        return m
    }
    private static func isClockwise(_ r: [CGPoint]) -> Bool { var a: CGFloat = 0; for i in r.indices { let p = r[i], q = r[(i + 1) % r.count]; a += p.x * q.y - q.x * p.y }; return a > 0 }
    /// Points along every closed line, about `step` apart.
    func rings(_ step: CGFloat) -> [[CGPoint]] {
        var out: [[CGPoint]] = [], now = CGPoint.zero, start = CGPoint.zero
        func go(_ to: CGPoint, _ at: (CGFloat) -> CGPoint, _ length: CGFloat) { let n = max(Int((length / step).rounded()), 1); for i in 1...n { out[out.count - 1].append(at(CGFloat(i) / CGFloat(n))) }; now = to }
        applyWithBlock { e in
            let p = e.pointee.points
            switch e.pointee.type {
            case .moveToPoint: out.append([p[0]]); now = p[0]; start = p[0]
            case .addLineToPoint: let a = now, b = p[0]; go(b, { CGPoint(x: a.x + (b.x - a.x) * $0, y: a.y + (b.y - a.y) * $0) }, hypot(b.x - a.x, b.y - a.y))
            case .addQuadCurveToPoint: let a = now, c = p[0], b = p[1]; go(b, { t in let u = 1 - t; return CGPoint(x: u * u * a.x + 2 * u * t * c.x + t * t * b.x, y: u * u * a.y + 2 * u * t * c.y + t * t * b.y) }, hypot(c.x - a.x, c.y - a.y) + hypot(b.x - c.x, b.y - c.y))
            case .addCurveToPoint: let a = now, c = p[0], d = p[1], b = p[2]; go(b, { t in let u = 1 - t, k = u * u * u, l = 3 * u * u * t, m = 3 * u * t * t, n = t * t * t; return CGPoint(x: k * a.x + l * c.x + m * d.x + n * b.x, y: k * a.y + l * c.y + m * d.y + n * b.y) }, (hypot(c.x - a.x, c.y - a.y) + hypot(d.x - c.x, d.y - c.y) + hypot(b.x - d.x, b.y - d.y) + hypot(b.x - a.x, b.y - a.y)) / 2)
            case .closeSubpath: let a = now, b = start; if hypot(b.x - a.x, b.y - a.y) > 0.01 { go(b, { CGPoint(x: a.x + (b.x - a.x) * $0, y: a.y + (b.y - a.y) * $0) }, hypot(b.x - a.x, b.y - a.y)) }; if out.last!.count > 1 { out[out.count - 1].removeLast() }
            @unknown default: break
            }
        }
        return out
    }
}
