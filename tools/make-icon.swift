// Draws the icons, all shapes made here. Each is 100 by 100 with its start at the top left.
// swift tools/make-icon.swift <name> <folder>     writes light.png, dark.png and tinted.png
// tools/icons.sh puts the chosen one in the app.
import AppKit

struct Colors { var field, cloth, stripe, wood, dark, extra: UInt32; var gap: UInt32 = 0x1C120B }
typealias P = CGPoint
func color(_ v: UInt32) -> CGColor { CGColor(srgbRed: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255, alpha: 1) }
func path(_ make: (CGMutablePath) -> Void) -> CGPath { let p = CGMutablePath(); make(p); return p }
extension CGContext {
    func fill(_ p: CGPath, _ v: UInt32) { addPath(p); setFillColor(color(v)); fillPath() }
    func line(_ p: CGPath, _ v: UInt32, _ w: CGFloat) { addPath(p); setStrokeColor(color(v)); setLineWidth(w); setLineCap(.round); setLineJoin(.round); strokePath() }
    func inside(_ p: CGPath, _ draw: () -> Void) { saveGState(); addPath(p); clip(); draw(); restoreGState() }
}

/// A clothespin holding a striped cloth on a line, by one point, so the stripes fall from it in folds.
func pinza(_ c: CGContext, _ k: Colors) {
    /// The upper edge of the cloth, further down by `y`. Lower stripes fall more gently.
    func drape(_ y: CGFloat) -> CGMutablePath {
        let p = CGMutablePath(), soft = max(0, 1 - y / 90)
        p.move(to: P(x: -14, y: 82 + y * 0.95))
        p.addCurve(to: P(x: 51.5, y: 44 + y), control1: P(x: 16, y: 80 + y * 0.95), control2: P(x: 50 - 9 * soft - 8, y: 70 + y * 0.8))
        p.addCurve(to: P(x: 114, y: 74 + y * 0.95), control1: P(x: 50 + 9 * soft + 8, y: 70 + y * 0.8), control2: P(x: 80, y: 76 + y * 0.95))
        return p
    }
    func closed(_ p: CGMutablePath) -> CGPath { p.addLine(to: P(x: 114, y: 240)); p.addLine(to: P(x: -14, y: 240)); p.closeSubpath(); return p }
    c.line(path { $0.move(to: P(x: -10, y: 43)); $0.addQuadCurve(to: P(x: 110, y: 40), control: P(x: 50, y: 53)) }, k.dark, 3.6)
    for n in 0..<8 { c.fill(closed(drape(Double(n) * 11.5)), n % 2 == 0 ? k.cloth : k.stripe) }
    c.saveGState(); c.translateBy(x: 50, y: 40); c.rotate(by: 0.13); c.translateBy(x: -50, y: -40)
    c.line(path { $0.move(to: P(x: 50, y: 36)); $0.addLine(to: P(x: 50, y: 63)) }, k.gap, 5)
    for side in [-1.0, 1.0] {
        c.saveGState(); c.translateBy(x: 50, y: 0); c.scaleBy(x: side, y: 1)
        c.fill(path {
            $0.move(to: P(x: 0.8, y: 35)); $0.addLine(to: P(x: 4.6, y: 10)); $0.addQuadCurve(to: P(x: 7.6, y: 7), control: P(x: 5, y: 7)); $0.addLine(to: P(x: 11.5, y: 7))
            $0.addQuadCurve(to: P(x: 14.4, y: 10.6), control: P(x: 14.8, y: 7)); $0.addLine(to: P(x: 10.6, y: 62)); $0.addQuadCurve(to: P(x: 7, y: 66), control: P(x: 10.3, y: 66))
            $0.addLine(to: P(x: 3, y: 66)); $0.addQuadCurve(to: P(x: 0.8, y: 63.5), control: P(x: 0.8, y: 66)); $0.addLine(to: P(x: 0.8, y: 52))
            $0.addQuadCurve(to: P(x: 0.8, y: 45), control: P(x: 4.4, y: 48.5)); $0.closeSubpath()
        }, k.wood); c.restoreGState()
    }
    c.line(path { $0.move(to: P(x: 38.6, y: 33.5)); $0.addLine(to: P(x: 61.4, y: 33.5)) }, k.extra, 4.6)
    c.restoreGState()
}

/// A shirt, trousers and a sock along a washing line.
func tendal(_ c: CGContext, _ k: Colors) {
    let shirt = path { p in for (n, q) in [(12, 38), (5, 58), (14, 62), (17, 54), (17, 82), (43, 84), (44, 56), (48, 64), (56, 59), (48, 41)].enumerated() { let q = P(x: q.0, y: q.1); n == 0 ? p.move(to: q) : p.addLine(to: q) }; p.closeSubpath() }
    let trousers = path { p in for (n, q) in [(62, 41), (59, 92), (70, 92), (74, 60), (79, 91), (90, 90), (85, 38)].enumerated() { let q = P(x: q.0, y: q.1); n == 0 ? p.move(to: q) : p.addLine(to: q) }; p.closeSubpath() }
    for (s, v) in [(shirt, k.cloth), (trousers, k.stripe)] { c.fill(s, v); c.line(s, v, 3) }
    c.inside(shirt) { c.fill(CGPath(ellipseIn: CGRect(x: 23, y: 30, width: 15, height: 17), transform: nil), k.field) }
    c.line(path { $0.move(to: P(x: -10, y: 31)); $0.addQuadCurve(to: P(x: 110, y: 31), control: P(x: 50, y: 50)) }, k.dark, 3.6)
    for (x, y) in [(16.0, 35.0), (45, 38), (64, 38), (84, 35)] { c.line(path { $0.move(to: P(x: x, y: y - 6)); $0.addLine(to: P(x: x, y: y + 7)) }, k.wood, 5) }
}

/// Shoulders one behind the other, as clothes on a rail are seen.
func perchero(_ c: CGContext, _ k: Colors) {
    for (n, v) in [k.extra, k.stripe, k.wood, k.cloth].enumerated() {
        let x = 92 - Double(n) * 22
        let s = path {
            $0.move(to: P(x: x - 6, y: 38)); $0.addCurve(to: P(x: x - 31, y: 56), control1: P(x: x - 12, y: 43), control2: P(x: x - 28, y: 43))
            $0.addLine(to: P(x: x - 36, y: 112)); $0.addLine(to: P(x: x + 36, y: 112)); $0.addLine(to: P(x: x + 31, y: 56))
            $0.addCurve(to: P(x: x + 6, y: 38), control1: P(x: x + 28, y: 43), control2: P(x: x + 12, y: 43)); $0.closeSubpath()
        }
        c.line(s, k.field, 5)
        c.line(path { $0.move(to: P(x: x, y: 40)); $0.addLine(to: P(x: x, y: 31)); $0.addCurve(to: P(x: x - 6, y: 22), control1: P(x: x + 8, y: 27), control2: P(x: x + 3, y: 14)) }, k.dark, 2.6)
        c.fill(s, v)
    }
    c.line(path { $0.move(to: P(x: -10, y: 19)); $0.addLine(to: P(x: 110, y: 19)) }, k.dark, 5)
}

let all: [String: ((CGContext, Colors) -> Void, light: Colors, dark: Colors)] = [
    "pinza": (pinza, Colors(field: 0xD4BE9A, cloth: 0xF8F0E0, stripe: 0xB4482C, wood: 0x5B3A24, dark: 0x5B3A24, extra: 0xF0D9AE, gap: 0xD4BE9A),
              Colors(field: 0x3A2E22, cloth: 0xEBDCC3, stripe: 0xB4482C, wood: 0xE0B273, dark: 0x9A7148, extra: 0x5B3A24)),
    "tendal": (tendal, Colors(field: 0xD4BE9A, cloth: 0xF8F0E0, stripe: 0x2F4B63, wood: 0xB4482C, dark: 0x5B3A24, extra: 0),
               Colors(field: 0x3A2E22, cloth: 0xEBDCC3, stripe: 0x6E93AD, wood: 0xD2643F, dark: 0xB88B55, extra: 0)),
    "perchero": (perchero, Colors(field: 0xF3E6CD, cloth: 0xB4482C, stripe: 0x6B7145, wood: 0xD9A441, dark: 0x5B3A24, extra: 0x2F4B63),
                 Colors(field: 0x211812, cloth: 0xC9583A, stripe: 0x8A9060, wood: 0xDDAE52, dark: 0xC79C68, extra: 0x5D839E)),
]
let grey: [String: Colors] = [
    "pinza": Colors(field: 0x161616, cloth: 0xB8B8B8, stripe: 0x555555, wood: 0xFFFFFF, dark: 0x7A7A7A, extra: 0x2A2A2A), "tendal": Colors(field: 0x161616, cloth: 0xFFFFFF, stripe: 0x9A9A9A, wood: 0xD0D0D0, dark: 0x6E6E6E, extra: 0),
    "perchero": Colors(field: 0x161616, cloth: 0xE0E0E0, stripe: 0x808080, wood: 0xB0B0B0, dark: 0xFFFFFF, extra: 0x5A5A5A),
]
func save(_ url: String, _ k: Colors, _ draw: (CGContext, Colors) -> Void) {
    let n = 1024, c = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    c.setFillColor(color(k.field)); c.fill(CGRect(x: 0, y: 0, width: n, height: n)); c.translateBy(x: 0, y: 1024); c.scaleBy(x: 10.24, y: -10.24)
    draw(c, k)
    let d = CGImageDestinationCreateWithURL(URL(filePath: url) as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(d, c.makeImage()!, nil); CGImageDestinationFinalize(d)
}
let args = CommandLine.arguments
guard args.count == 3, let icon = all[args[1]], let plain = grey[args[1]] else { print("make-icon <\(all.keys.sorted().joined(separator: "|"))> <folder>"); exit(1) }
try FileManager.default.createDirectory(atPath: args[2], withIntermediateDirectories: true)
save("\(args[2])/light.png", icon.light, icon.0); save("\(args[2])/dark.png", icon.dark, icon.0); save("\(args[2])/tinted.png", plain, icon.0)
