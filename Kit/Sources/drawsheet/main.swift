import CoreGraphics
import Drawings
import Foundation
import ImageIO
import Model
import UniformTypeIdentifiers

// drawsheet <what> <out.png>: pictures for looking at the drawings without a simulator.
let args = CommandLine.arguments
func save(_ c: CGContext, _ path: String) {
    let d = CGImageDestinationCreateWithURL(URL(filePath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(d, c.makeImage()!, nil); CGImageDestinationFinalize(d)
}
/// A canvas with 0,0 at the top left.
func canvas(_ w: Int, _ h: Int, _ paper: Tint) -> CGContext {
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x: 0, y: CGFloat(h)); c.scaleBy(x: 1, y: -1); fill(c, CGRect(x: 0, y: 0, width: w, height: h), paper); return c
}
func fill(_ c: CGContext, _ r: CGRect, _ t: Tint) { c.setFillColor(CGColor(srgbRed: t.red, green: t.green, blue: t.blue, alpha: 1)); c.fill(r) }

let paper = Tint(hex: args.contains("dark") ? 0x3A2E22 : 0xCDB48F)
/// Every piece in a grid, on its hanger, all at the same scale within a row.
func sheet(_ pieces: [Piece], _ out: String, columns: Int, cell: CGSize) {
    let rows = (pieces.count + columns - 1) / columns, c = canvas(Int(cell.width) * columns, Int(cell.height) * rows, paper)
    for (n, p) in pieces.enumerated() {
        let s = Garments.sketch(p), g = p.type.group, (behind, front) = g.hangs ? Garments.hanger(for: g) : ([], [])
        let all = Sketch(layers: behind + s.layers + front, box: Garments.frame(s, group: g, hung: true))
        all.draw(in: c, rect: CGRect(x: CGFloat(n % columns) * cell.width, y: CGFloat(n / columns) * cell.height, width: cell.width, height: cell.height).insetBy(dx: 10, dy: 10))
    }
    save(c, out)
}
switch args.count > 1 ? args[1] : "" {
case "kinds": sheet(Kind.allCases.map { Piece($0) }, args[2], columns: 9, cell: CGSize(width: 190, height: 230))
case "cuts":
    var all: [Piece] = []
    for k in Kind.allCases where args.count < 4 || args[3...].contains(k.rawValue) {
        func add(_ change: (inout Cut) -> Void) { var c = k.usualCut; change(&c); all.append(Piece(k, cut: c)) }
        for x in k.sleeves { add { $0.sleeve = x } }; for x in k.necks { add { $0.neck = x } }; for x in k.lengths { add { $0.length = x } }; for x in k.fits { add { $0.fit = x } }; for x in k.fronts { add { $0.front = x } }
    }
    sheet(all, args[2], columns: 10, cell: CGSize(width: 170, height: 210))
case "patterns":
    var all: [Piece] = []
    for k in [Kind.tshirt, .shirt, .dress, .skirt, .knitwear, .scarf, .sneakers, .socks] { for p in k.patterns { all.append(Piece(k, colors: [.named("cream"), .named("rust")], pattern: p)) } }
    sheet(all, args[2], columns: 9, cell: CGSize(width: 180, height: 210))
case "colors": sheet(Tint.palette.map { Piece(.knitwear, colors: [$0.tint]) }, args[2], columns: 9, cell: CGSize(width: 180, height: 190))
default: print("drawsheet kinds|cuts|patterns|colors out.png")
}
