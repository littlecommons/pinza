import CoreGraphics
import Drawings
import Exchange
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

let paper = Tint(hex: args.contains("dark") ? 0x3A2E22 : 0xD4BE9A)
/// Every piece in a grid, on its hanger, all at the same scale within a row.
func sheet(_ pieces: [Piece], _ out: String, columns: Int, cell: CGSize, same: Bool = false) {
    let rows = (pieces.count + columns - 1) / columns, c = canvas(Int(cell.width) * columns, Int(cell.height) * rows, paper)
    for (n, p) in pieces.enumerated() {
        let s = Garments.sketch(p), g = p.type.group, (behind, front) = g.hangs ? Garments.hanger(for: g) : ([], [])
        let all = Sketch(layers: behind + s.layers + front, box: Garments.frame(s, group: g, hung: true))
        // Truly the same scale, as on a rail, or each as large as it goes.
        let r = CGRect(x: CGFloat(n % columns) * cell.width, y: CGFloat(n / columns) * cell.height, width: cell.width, height: cell.height), k = r.width / 104, b = all.box
        all.draw(in: c, rect: same ? CGRect(x: r.midX - b.width * k / 2, y: r.minY + 4, width: b.width * k, height: b.height * k) : r.insetBy(dx: 10, dy: 10))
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
case "near":
    // drawsheet near: the pairs of cuts that look most alike at the size of a tile.
    for (id, traits) in [("tshirt", [Trait.neck, .collar, .fit, .length, .shoulders, .sleeve, .arm, .cuff, .hem]), ("shirt", [.collar, .fit, .length, .shoulders, .hem]), ("jumper", [.neck, .collar, .fit, .length]), ("bomber", [.collar, .fit, .length, .closing]), ("jeans", [.leg, .length, .top, .ends]), ("skirt", [.skirt, .length, .hem, .top]), ("dress", [.fit, .neck, .waist, .skirt, .length])] {
        for t in traits { let d = Form.named(id)!.design, all = Garments.options(d, t); var out: [(Double, String)] = []
            for (n, a) in all.enumerated() { for b in all[(n + 1)...] { var x = d, y = d; x[t] = a.id; y[t] = b.id; out.append((Garments.difference(x, y), "\(a.id)~\(b.id)")) } }
            print(id, t, all.count, out.sorted { $0.0 < $1.0 }.prefix(5).map { "\($0.1) \(String(format: "%.1f", $0.0 * 100))" }.joined(separator: "  ")) }
    }
case "try":
    // drawsheet try out.png <columns> <width of a cell> "tshirt neck:v" "tshirt fit:boxy" …: any recipes side by side, small ones as on a rail. "^hem:3,-4" pulls a point.
    let w = CGFloat(Double(args[4])!), all = args[5...].compactMap { l -> Piece? in let p = l.split(separator: " ", maxSplits: 1).map(String.init); guard var d = Form.named(p[0])?.design else { print("no form", p[0]); return nil }; if p.count > 1 {
        let words = p[1].split(separator: " "); for w in words where w.hasPrefix("^") { let q = w.dropFirst().split(separator: ":"), v = q[1].split(separator: ",").map { Double($0)! }; d.pulls[String(q[0])] = Pull(x: v[0], y: v[1]) }
        let wrong = d.read(words.filter { !$0.hasPrefix("^") }.joined(separator: " ")); if !wrong.isEmpty { print(l, wrong) } }; return Piece(d) }
    sheet(all, args[2], columns: Int(args[3])!, cell: CGSize(width: w, height: w * 1.2), same: true)
case "speed":
    // How long a full closet takes to draw for the first time, as large as on the rail of a phone.
    let all = try! String(contentsOfFile: "pieces.txt", encoding: .utf8).split(separator: "\n").filter { !$0.hasPrefix("#") }.compactMap { l -> Piece? in
        let w = l.split(separator: "|")[1].trimmingCharacters(in: .whitespaces).split(separator: " ", maxSplits: 1).map(String.init); guard var d = Form.named(w[0])?.design else { return nil }; if w.count > 1 { _ = d.read(w[1]) }; return Piece(d) }
    var times: [(Double, String)] = []
    for p in all { let t = ContinuousClock().measure { _ = Garments.image(Garments.sketch(Look(p)), group: p.type.group, scale: 1.6 * 3, hung: true) }; times.append((Double(t.components.attoseconds) / 1e15 + Double(t.components.seconds) * 1000, p.title)) }
    times.sort { $0.0 > $1.0 }; print(all.count, "pieces,", Int(times.map(\.0).reduce(0, +)), "ms. slowest:", times.prefix(6).map { "\($0.1) \(Int($0.0))" }.joined(separator: ", "))
case "before": sheet(Kind.allCases.flatMap { k -> [Piece] in let p = Piece(k); return [p, Piece(Design(from: p))] }, args[2], columns: 10, cell: CGSize(width: 176, height: 190))
case "forms", "list":
    // Every starting point, or the hundred pieces of pieces.txt. A third word takes only some: a shelf, or a part of the name.
    let only = args.count > 3 ? args[3] : ""
    var all: [Piece] = []
    if args[1] == "forms" { all = Form.all.filter { only.isEmpty || $0.kind.group.rawValue == only || $0.family.rawValue == only || $0.id.contains(only) }.map { Piece($0.design) } }
    else { for (n, l) in try! String(contentsOfFile: "pieces.txt", encoding: .utf8).split(separator: "\n").filter({ !$0.hasPrefix("#") }).enumerated() {
        let p = l.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }, w = p[1].split(separator: " ", maxSplits: 1); guard let f = Form.named(String(w[0])) else { print("no form", w[0]); continue }
        var d = f.design; if w.count > 1 { let wrong = d.read(String(w[1])); if !wrong.isEmpty { print(p[0], wrong) } }
        if only.isEmpty || only.split(separator: "+").contains(where: { p[0].contains($0) }) || only.split(separator: "-").compactMap({ Int($0) }).count == 2 && (Int(only.split(separator: "-")[0])!...Int(only.split(separator: "-")[1])!).contains(n) { all.append(Piece(d, name: p[0])) }
    } }
    sheet(all, args[2], columns: all.count <= 24 ? 5 : 8, cell: CGSize(width: 220, height: 270))
case "patterns":
    var all: [Piece] = []
    for k in [Kind.tshirt, .shirt, .dress, .skirt, .knitwear, .scarf, .sneakers, .socks] { for p in k.patterns { all.append(Piece(k, colors: [.named("cream"), .named("rust")], pattern: p)) } }
    sheet(all, args[2], columns: 9, cell: CGSize(width: 180, height: 210))
case "colors": sheet(Tint.palette.map { Piece(.knitwear, colors: [$0.tint]) }, args[2], columns: 9, cell: CGSize(width: 180, height: 190))
case "photo":
    // A pretend photo to try the photo page with: pieces on a bed sheet, a little crooked, with a shadow.
    let names = args[3...].compactMap(Kind.init(rawValue:)), w = 900 * max(names.count, 1), h = 1200, c = canvas(w, h, Tint(hex: 0xE4DED2))
    var r = SystemRandomNumberGenerator()
    for _ in 0..<60000 { let g = Double.random(in: 0.82...0.95, using: &r); c.setFillColor(CGColor(srgbRed: g, green: g * 0.98, blue: g * 0.93, alpha: 0.35)); c.fill(CGRect(x: .random(in: 0...CGFloat(w), using: &r), y: .random(in: 0...CGFloat(h), using: &r), width: 9, height: 2)) }
    let tints = ["rust", "denim", "forest", "mustard", "black"].map { Tint.named($0) }
    for (n, k) in names.enumerated() {
        c.saveGState(); c.translateBy(x: CGFloat(n) * 900 + 450, y: 600); c.rotate(by: n % 2 == 0 ? 0.05 : -0.07); c.setShadow(offset: CGSize(width: 6, height: -10), blur: 22, color: CGColor(gray: 0, alpha: 0.4)); c.beginTransparencyLayer(auxiliaryInfo: nil)
        Garments.sketch(Piece(k, colors: [tints[(n + names.count) % tints.count]])).draw(in: c, rect: CGRect(x: -340, y: -460, width: 680, height: 920)); c.endTransparencyLayer(); c.restoreGState()
    }
    save(c, args[2])
case "pngs":
    // Cut out pictures as people have them, to try with the photo picker and with files.
    func png(_ name: String, _ w: Int, _ h: Int, _ paint: (CGContext) -> Void) {
        let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.translateBy(x: 0, y: CGFloat(h)); c.scaleBy(x: 1, y: -1); paint(c); save(c, args[2] + "/" + name + ".png")
    }
    func wear(_ c: CGContext, _ k: Kind, _ color: String, _ r: CGRect) { c.beginTransparencyLayer(auxiliaryInfo: nil); Garments.sketch(Piece(k, colors: [.named(color)])).draw(in: c, rect: r); c.endTransparencyLayer() }
    png("soft", 1200, 1400) { c in c.setShadow(offset: .zero, blur: 40, color: CGColor(srgbRed: 0.75, green: 0.15, blue: 0.12, alpha: 0.9)); wear(c, .tshirt, "red", CGRect(x: 200, y: 200, width: 800, height: 1000)) }
    png("small", 3000, 4000) { c in wear(c, .jeans, "black", CGRect(x: 2300, y: 3000, width: 420, height: 700)) }
    png("white", 1000, 1300) { c in wear(c, .dress, "white", CGRect(x: 60, y: 60, width: 880, height: 1180)) }
    png("two", 2000, 1200) { c in wear(c, .shirt, "light blue", CGRect(x: 60, y: 100, width: 800, height: 1000)); wear(c, .skirt, "burgundy", CGRect(x: 1100, y: 100, width: 800, height: 1000)) }
    png("solid", 1000, 1200) { c in c.setFillColor(CGColor(srgbRed: 0.9, green: 0.88, blue: 0.84, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: 1000, height: 1200)); wear(c, .knitwear, "forest", CGRect(x: 120, y: 120, width: 760, height: 960)) }
case "copy":
    // A closet file with photos that were really cut out, because the simulator can't do that itself.
    var pieces: [Piece] = [], pictures: [UUID: Data] = [:]
    for path in args[3...] {
        for s in Seeing.split(try! Data(contentsOf: URL(filePath: path))) {
            let o = UUID(), cut = s.cutout.map { $0 == s.original ? o : UUID() }; pictures[o] = s.original; if let cut { pictures[cut] = s.cutout }
            var p = Piece(s.kind ?? .other, colors: s.colors); p.photo = Photo(original: o, cutout: cut, aspect: Pictures.aspect(s.original), cutoutAspect: s.cutout.flatMap(Pictures.aspect)); p.showsPhoto = true; pieces.append(p)
            print(path.split(separator: "/").last!, s.kind?.name ?? "?", p.color.name, s.cutout != nil ? "cut out" : "whole")
        }
    }
    try! Parcel(closet: Closet(pieces: pieces), pictures: pictures).file().write(to: URL(filePath: args[2]))
default: print("drawsheet kinds|cuts|patterns|colors out.png, drawsheet photo out.png kind kind ..., drawsheet pngs folder, or drawsheet copy out.zip photo photo ...")
}
