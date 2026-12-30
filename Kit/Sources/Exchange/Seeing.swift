import CoreGraphics
import CoreImage
import Foundation
import Model
import Vision

/// Looks at a photo of clothes, on the device and nowhere else.
public enum Seeing {
    public struct Seen: Sendable, Identifiable {
        public let id = UUID()
        /// The photo as it is kept.
        public var original: Data
        /// Only the piece, cut close, when it could be told from what's behind it.
        public var cutout: Data?
        /// How many separate things the photo shows. Two may be a pair of shoes, so nothing is split without asking.
        public var things: Int
        public var colors: [Tint]
        public var kind: Kind?
    }

    /// One photo as one piece. nil when it isn't a picture.
    public static func look(at data: Data) -> Seen? {
        if let (image, clear) = alreadyCut(data) { return clear.box.flatMap { ready(Pictures.part(image, $0, side: large), things: clear.things.count) } }
        guard let image = Pictures.image(data), let original = Pictures.kept(image) else { return nil }
        let found = things(in: image)
        let cut = found.flatMap { $0.cut($0.all) }
        return seen(original: original, image: image, cut: cut, things: found?.all.count ?? 0, words: words(for: image))
    }

    /// Several things that were photographed together, each as a piece of its own, from left to right.
    public static func split(_ data: Data) -> [Seen] {
        if let (image, clear) = alreadyCut(data) { return clear.things.count > 1 ? clear.things.sorted { $0.box.minX < $1.box.minX }.compactMap { ready(clear.only($0, of: image), things: 1) } : look(at: data).map { [$0] } ?? [] }
        guard let image = Pictures.image(data), let found = things(in: image), found.all.count > 1 else { return look(at: data).map { [$0] } ?? [] }
        return found.all.compactMap { n -> (CGFloat, Seen)? in
            guard let cut = found.cut([n]), let box = found.box(n) else { return nil }
            let around = box.insetBy(dx: -box.width * 0.06, dy: -box.height * 0.06).intersection(CGRect(x: 0, y: 0, width: image.width, height: image.height))
            guard let part = image.cropping(to: around), let original = Pictures.jpeg(part) else { return nil }
            return (box.minX, seen(original: original, image: part, cut: cut, things: 1, words: words(for: part)))
        }
        .sorted { $0.0 < $1.0 }.map(\.1)
    }

    // MARK: Pictures that are cut out already

    /// How closely a picture is read before the empty space goes, so that a small piece in a large picture stays sharp.
    private static let large = 4096

    /// A picture with a see-through background, such as a PNG from a shop. It must not be cut out again: that could only make it worse.
    private static func alreadyCut(_ data: Data) -> (CGImage, SeeThrough)? {
        guard SeeThrough.mayBe(data), let image = Pictures.image(data, side: large), let clear = SeeThrough(image), clear.isCutOut else { return nil }
        return (image, clear)
    }
    /// The piece without the empty space around it. It is the original and the cutout in one.
    private static func ready(_ image: CGImage?, things: Int) -> Seen? {
        // The first time the edge is only found roughly, the second time closely.
        guard let image, let box = SeeThrough(image)?.box, let piece = Pictures.part(image, box), let kept = Pictures.clear(piece) else { return nil }
        let look = Pixels(piece, side: 72)?.colors(onlyMiddle: false) ?? [], isLight = (look.first?.lightness ?? 0) > 60
        // The words are about a picture without holes, on a ground that the piece stands out from.
        let whole = Pictures.part(piece, side: 800, on: CGColor(gray: isLight ? 0.35 : 1, alpha: 1), margin: 0.12)
        return Seen(original: kept, cutout: kept, things: things, colors: look, kind: whole.flatMap { kind(words(for: $0)) } ?? dyed(Pixels(piece, side: 96)?.kind, look))
    }

    private static func seen(original: Data, image: CGImage, cut: CGImage?, things: Int, words: [String: Float]) -> Seen {
        let outline = cut.flatMap { Pixels($0, side: 96) }
        let colors = Pixels(cut ?? image, side: 72)?.colors(onlyMiddle: cut == nil) ?? []
        return Seen(original: original, cutout: cut.flatMap(Pictures.clear), things: things, colors: colors, kind: kind(words) ?? dyed(outline?.kind, colors))
    }

    /// Blue trousers the shade of denim are nearly always jeans.
    static func dyed(_ k: Kind?, _ colors: [Tint]) -> Kind? { k == .trousers && colors.first?.name == "denim" ? .jeans : k }

    // MARK: Cutting out

    private struct Found {
        let handler: VNImageRequestHandler, observation: VNInstanceMaskObservation, all: IndexSet, boxes: [Int: CGRect]
        func box(_ n: Int) -> CGRect? { boxes[n] }
        func cut(_ which: IndexSet) -> CGImage? {
            guard let buffer = try? observation.generateMaskedImage(ofInstances: which, from: handler, croppedToInstancesExtent: true) else { return nil }
            let i = CIImage(cvPixelBuffer: buffer)
            return CIContext().createCGImage(i, from: i.extent, format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
        }
    }

    private static func things(in image: CGImage) -> Found? {
        let handler = VNImageRequestHandler(cgImage: image), request = VNGenerateForegroundInstanceMaskRequest()
        guard (try? handler.perform([request])) != nil, let o = request.results?.first, !o.allInstances.isEmpty else { return nil }
        // Where each thing is and how large, from the small mask in which every pixel says whose it is.
        let mask = o.instanceMask; CVPixelBufferLockBaseAddress(mask, .readOnly); defer { CVPixelBufferUnlockBaseAddress(mask, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(mask) else { return nil }
        let w = CVPixelBufferGetWidth(mask), h = CVPixelBufferGetHeight(mask), row = CVPixelBufferGetBytesPerRow(mask)
        var area: [Int: Int] = [:], low: [Int: (Int, Int)] = [:], high: [Int: (Int, Int)] = [:]
        for y in 0..<h { for x in 0..<w {
            let n = Int(base.load(fromByteOffset: y * row + x, as: UInt8.self)); guard n > 0 else { continue }
            area[n, default: 0] += 1
            let l = low[n] ?? (x, y), u = high[n] ?? (x, y); low[n] = (min(l.0, x), min(l.1, y)); high[n] = (max(u.0, x), max(u.1, y))
        } }
        let largest = area.values.max() ?? 0
        // Crumbs are not clothes.
        let all = IndexSet(o.allInstances.filter { (area[$0] ?? 0) * 12 > largest })
        guard !all.isEmpty, largest * 60 > w * h else { return nil }
        let sx = CGFloat(image.width) / CGFloat(w), sy = CGFloat(image.height) / CGFloat(h)
        let boxes = Dictionary(uniqueKeysWithValues: all.compactMap { n in low[n].flatMap { l in high[n].map { u in (n, CGRect(x: CGFloat(l.0) * sx, y: CGFloat(l.1) * sy, width: CGFloat(u.0 - l.0 + 1) * sx, height: CGFloat(u.1 - l.1 + 1) * sy)) } } })
        return Found(handler: handler, observation: o, all: all, boxes: boxes)
    }

    // MARK: What it is

    private static func words(for image: CGImage) -> [String: Float] {
        let r = VNClassifyImageRequest()
        guard (try? VNImageRequestHandler(cgImage: image).perform([r])) != nil else { return [:] }
        return Dictionary((r.results ?? []).filter { $0.confidence > 0.25 }.map { ($0.identifier, $0.confidence) }, uniquingKeysWith: max)
    }
    /// Only words that mean one kind. A t-shirt and a jumper are both just "clothing", so the outline has to tell.
    static func kind(_ words: [String: Float]) -> Kind? {
        let known: [(String, Kind)] = [("jeans", .jeans), ("high_heel", .heels), ("sandal", .sandals), ("boot", .boots), ("sneaker", .sneakers), ("hoodie", .sweatshirt), ("backpack", .backpack), ("purse", .bag), ("baseball_hat", .cap), ("sunhat", .hat), ("cowboy_hat", .hat), ("necktie", .tie),
                                         ("sunglasses", .glasses), ("eyeglasses", .glasses), ("watch", .watch), ("scarf", .scarf), ("glove", .gloves), ("sock", .socks), ("swimsuit", .swimwear), ("jewelry", .jewelry), ("gown", .dress), ("wedding_dress", .dress), ("suit", .blazer), ("jacket", .jacket), ("hat", .hat), ("shoes", .shoes), ("footwear", .shoes), ("bag", .bag)]
        return known.filter { words[$0.0] != nil }.max { words[$0.0]! < words[$1.0]! }?.1
    }
}

/// A small copy of a picture to count in.
struct Pixels {
    let w: Int, h: Int, rgba: [UInt8]
    init?(_ image: CGImage, side: Int) {
        let s = Double(side) / Double(max(image.width, image.height)), w = max(Int(Double(image.width) * s), 1), h = max(Int(Double(image.height) * s), 1)
        var bytes = [UInt8](repeating: 0, count: w * h * 4)
        let ok = bytes.withUnsafeMutableBytes { b -> Bool in
            guard let c = CGContext(data: b.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            c.interpolationQuality = .medium; c.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h)); return true
        }
        guard ok else { return nil }
        (self.w, self.h, rgba) = (w, h, bytes)
    }
    private func isThere(_ x: Int, _ y: Int) -> Bool { rgba[(y * w + x) * 4 + 3] > 127 }

    /// The main color, and a second one when there is clearly another.
    func colors(onlyMiddle: Bool) -> [Tint] {
        // Thin fabric can be see-through everywhere.
        var all: [Tint] = []; let least: UInt8 = stride(from: 3, to: rgba.count, by: 4).contains { rgba[$0] > 240 } ? 240 : 60
        for y in 0..<h { for x in 0..<w {
            if onlyMiddle, abs(Double(x) / Double(w) - 0.5) > 0.22 || abs(Double(y) / Double(h) - 0.5) > 0.22 { continue }
            let i = (y * w + x) * 4; guard rgba[i + 3] > least else { continue }
            let a = Double(rgba[i + 3]); all.append(Tint(min(Double(rgba[i]) / a, 1), min(Double(rgba[i + 1]) / a, 1), min(Double(rgba[i + 2]) / a, 1)))
        } }
        guard all.count > 12 else { return [] }
        // Gathers the pixels around five centers, starting from spread out lightnesses.
        let labs = all.map(\.lab), order = labs.indices.sorted { labs[$0].l < labs[$1].l }
        var centers = [0.08, 0.3, 0.5, 0.7, 0.92].map { labs[order[Int(Double(order.count - 1) * $0)]] }, owner = [Int](repeating: 0, count: labs.count)
        func far(_ a: (l: Double, a: Double, b: Double), _ b: (l: Double, a: Double, b: Double)) -> Double { 0.55 * pow(a.l - b.l, 2) + pow(a.a - b.a, 2) + pow(a.b - b.b, 2) }
        for _ in 0..<10 {
            for i in labs.indices { owner[i] = centers.indices.min { far(labs[i], centers[$0]) < far(labs[i], centers[$1]) }! }
            for c in centers.indices { let m = labs.indices.filter { owner[$0] == c }; if !m.isEmpty { let n = Double(m.count); centers[c] = (m.reduce(0) { $0 + labs[$1].l } / n, m.reduce(0) { $0 + labs[$1].a } / n, m.reduce(0) { $0 + labs[$1].b } / n) } }
        }
        var heaps = centers.indices.map { c in all.indices.filter { owner[$0] == c } }.filter { !$0.isEmpty }.map { m -> (Tint, Int) in
            let n = Double(m.count); return (Tint(m.reduce(0) { $0 + all[$1].red } / n, m.reduce(0) { $0 + all[$1].green } / n, m.reduce(0) { $0 + all[$1].blue } / n), m.count) }.sorted { $0.1 > $1.1 }
        // Shades and folds of one fabric are one color.
        var out: [(Tint, Int)] = []
        while let next = heaps.first {
            heaps.removeFirst()
            if let i = out.firstIndex(where: { $0.0.distance(to: next.0) < 24 }) { let t = Double(next.1) / Double(out[i].1 + next.1); out[i] = (out[i].0.mixed(with: next.0, t), out[i].1 + next.1) } else { out.append(next) }
        }
        out.sort { $0.1 > $1.1 }
        return out.enumerated().filter { $0.offset == 0 || Double($0.element.1) > 0.16 * Double(all.count) }.prefix(2).map(\.element.0).map { t in
            // White fabric is never quite white in a photo.
            t.lightness > 80 && t.chroma < 7 ? .named("white") : t
        }
    }

    /// What it may be, going by its outline alone. Only a suggestion, which the person can change with one touch.
    var kind: Kind? {
        func runs(_ y: Int) -> [Range<Int>] {
            var out: [Range<Int>] = [], from: Int?
            for x in 0...w { let on = x < w && isThere(x, y); if on, from == nil { from = x }; if !on, let f = from { if x - f > max(w / 24, 1) { out.append(f..<x) }; from = nil } }
            return out
        }
        func span(_ y: Int) -> Double { let r = runs(y); return r.isEmpty ? 0 : Double(r.last!.upperBound - r[0].lowerBound) }
        guard w > 8, h > 8 else { return nil }
        let tall = Double(h) / Double(w), low = (Int(Double(h) * 0.72)..<Int(Double(h) * 0.92)), top = (Int(Double(h) * 0.12)..<Int(Double(h) * 0.35))
        let split = low.count { y in let r = runs(y); return r.count == 2 && abs(Double(r[0].count - r[1].count)) < 0.5 * Double(r[0].count + r[1].count) }
        let isSplit = Double(split) > 0.6 * Double(low.count)
        func mean(_ r: Range<Int>) -> Double { r.isEmpty ? 0 : r.reduce(0) { $0 + span($1) } / Double(r.count) }
        // The waist of trousers is nearly as wide as their legs. Arms hanging beside a body make three.
        if isSplit { return tall > 1.35 ? .trousers : tall > 0.65 ? .shorts : .shoes }
        let above = mean(top), below = mean(low)
        if tall < 0.62 { return .shoes }
        let threes = (Int(Double(h) * 0.45)..<Int(Double(h) * 0.7)).count { runs($0).count >= 3 }
        if threes > h / 14 { return tall > 1.5 ? .coat : .knitwear }
        if tall > 1.45 { return .dress }
        let waist = (Int(Double(h) * 0.3)..<Int(Double(h) * 0.5)).map(span).min() ?? 0
        if waist < above * 0.8, waist < below * 0.75, tall > 1.1 { return .dress }
        // A shoe from the side opens at one end. Clothes are nearly the same left and right.
        func middle(_ r: Range<Int>) -> Double { let m = r.compactMap { y -> Double? in let x = runs(y); return x.isEmpty ? nil : Double(x[0].lowerBound + x.last!.upperBound) / 2 }; return m.isEmpty ? 0 : m.reduce(0, +) / Double(m.count) }
        if tall < 0.95, abs(middle(top) - middle(low)) > 0.09 * Double(w) { return .shoes }
        if above > below * 1.18 { return .tshirt }
        if below > above * 1.25 { return .skirt }
        return nil
    }
}
