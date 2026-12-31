import CoreGraphics
import Foundation
import Model

/// What a drawing depends on, and nothing else, so that it can be kept and used again.
public struct Look: Hashable, Sendable {
    public var type: Kind, cut: Cut, pattern: Pattern, main: Tint, second: Tint
    /// Made in the editor. It says everything, and the rest only the nearest old drawing.
    public var design: Design?
    public init(_ p: Piece) { design = p.design; type = p.type; cut = p.cut.fitted(to: p.type); pattern = p.pattern; main = p.color; second = p.second }
}

public enum Garments {
    /// The piece alone, without a hanger.
    public static func sketch(_ l: Look) -> Sketch {
        if let d = l.design { return sketch(d, hangs: l.type.group.hangs) }
        var p = Pen(main: l.main, second: l.second, pattern: l.pattern)
        if !l.type.group.hangs { p.fine = 0.62 }
        if l.type == .dress { p.meets = 41 }
        switch l.type.group {
        case .tops: p.top(l.type, l.cut)
        case .layers: p.layer(l.type, l.cut)
        case .bottoms: p.lower(l.type, l.cut)
        case .whole: p.whole(l.type, l.cut)
        case .shoes: p.shoes(l.type, l.cut)
        case .accessories, .underneath: p.thing(l.type, l.cut)
        }
        return p.sketch(hook: l.type.group.hangs ? CGPoint(x: 0, y: hookTop) : nil)
    }
    public static func sketch(_ p: Piece) -> Sketch { sketch(Look(p)) }
    public static func sketch(_ d: Design, hangs: Bool) -> Sketch {
        var t = Tailor(d)
        switch d.family {
        case .upper, .dress, .overall: t.upper(); case .trousers, .skirt: t.lower(); case .drape: t.drape()
        case .shoe: t.shoes(); case .bag: t.bag(); case .hat: t.hat(); case .scarf: t.scarf(); case .glove: t.glove(); case .belt: t.belts(); case .tie: t.ties()
        case .glasses: t.eyewear(); case .jewelry: t.jewelry(); case .watch: t.watch(); case .sock: t.sock(); case .brief: t.brief(); case .bra: t.bra(); case .fold: t.folded()
        }
        // Pairs were pulled before there were two of them.
        if ![.shoe, .glove, .sock].contains(d.family) { t.layers = t.warped(t.layers) }
        return Pen.sketch(t.layers, hook: hangs ? CGPoint(x: 0, y: hookTop) : nil)
    }

    /// A square of 24 centimeters of a fabric.
    public static func cloth(_ p: Paint, side: Int) -> CGImage? {
        var t = Tailor(Design(form: "tshirt")); t.cloth(CGPath(rect: CGRect(x: -16, y: -16, width: 32, height: 32), transform: nil), .body, folds: false, edge: false, paint: p)
        guard let c = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let k = CGFloat(side) / 24; c.translateBy(x: CGFloat(side) / 2, y: CGFloat(side) / 2); c.scaleBy(x: k, y: -k); Sketch(layers: t.layers, box: .zero).paint(in: c); return c.makeImage()
    }

    /// Where the top of a hook is, above the shoulders or the waist.
    static let hookTop: CGFloat = -16

    static let wood = Tint(hex: 0xA9794B), steel = Tint(hex: 0x8E8A84)
    /// The hanger behind a piece. Trousers and skirts are held by two pegs.
    public static func hanger(for g: Shelf) -> (behind: [Layer], front: [Layer]) {
        let hook = curve("M 0 -3 L 0 -8 C 0 -10 3.4 -10.4 3.4 -13.4 C 3.4 -17 -3 -17 -3 -13.2"), dark = Pen.ink(for: wood)
        if g == .bottoms {
            let bar = box(-15, -5.4, 30, 2.4, 1.2)
            return ([Layer(path: hook, tint: dark, line: Pen.width), Layer(path: bar, tint: wood), Layer(path: bar, tint: dark, line: Pen.width)], [peg.moved(-11, -5.4), peg.moved(11, -5.4)].flatMap(pegLayers))
        }
        let arms = curve("M 0 -4 C 6 -3.6 14 0.4 20 5 C 21.4 6.4 20.4 8 18.6 7.4 C 12 4.4 5 1.6 0 1.4 C -5 1.6 -12 4.4 -18.6 7.4 C -20.4 8 -21.4 6.4 -20 5 C -14 0.4 -6 -3.6 0 -4 Z")
        return ([Layer(path: hook, tint: dark, line: Pen.width), Layer(path: arms, tint: wood), Layer(path: arms, tint: dark, line: Pen.width)], [])
    }
    /// A clothespin seen from the front, its top at 0.
    static var peg: CGPath { box(-1.5, 0, 3, 10, 0.9) }
    static func pegLayers(_ p: CGPath) -> [Layer] {
        let b = p.boundingBox, dark = Pen.ink(for: wood)
        return [Layer(path: p, tint: Tint(hex: 0xD9B382)), Layer(path: curve("M \(b.midX) \(b.minY + 0.6) L \(b.midX) \(b.maxY - 0.6)"), tint: dark, line: Pen.width * 0.8), Layer(path: p, tint: dark, line: Pen.width * 0.8), Layer(path: box(b.minX - 0.4, b.minY + b.height * 0.36, b.width + 0.8, 1.5, 0.6), tint: steel)]
    }
    public static func pegs(at points: [CGPoint]) -> [Layer] { points.flatMap { pegLayers(peg.moved($0.x, $0.y)) } }

    /// A picture of the piece, `height` pixels for each centimeter. With `hung`, on its hanger.
    public static func image(_ sketch: Sketch, group: Shelf, scale: CGFloat, hung: Bool) -> CGImage? {
        let (behind, front) = hung && group.hangs ? hanger(for: group) : ([], [])
        let b = frame(sketch, group: group, hung: hung)
        let w = Int((b.width * scale).rounded(.up)), h = Int((b.height * scale).rounded(.up))
        guard w > 0, h > 0, w < 6000, h < 6000, let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        c.translateBy(x: 0, y: CGFloat(h)); c.scaleBy(x: scale, y: -scale); c.translateBy(x: -b.minX, y: -b.minY)
        Sketch(layers: behind + sketch.layers + front, box: b).paint(in: c)
        return c.makeImage()
    }
    /// The space a picture of it covers, in centimeters.
    public static func frame(_ s: Sketch, group: Shelf, hung: Bool) -> CGRect {
        guard hung, group.hangs else { return s.box }
        return s.box.union(CGRect(x: -4.2, y: hookTop - 1, width: 8.4, height: 4))
    }
}
