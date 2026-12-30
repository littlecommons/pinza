import CoreGraphics
import Foundation
import ImageIO

/// Where a picture is see-through, and what stands in it. Counted in a small copy.
struct SeeThrough {
    struct Thing { var box: CGRect; fileprivate var numbers: Set<Int> }
    /// How much of the picture is empty, from 0 to 1.
    let empty: Double
    /// Whether nothing shows through anywhere, as in a photo that only happens to be a PNG.
    let isSolid: Bool
    /// Around everything in it, in the picture's own pixels. nil when the picture is empty.
    let box: CGRect?
    /// The separate things in it, without crumbs.
    let things: [Thing]
    private let w: Int, h: Int, owner: [Int]

    /// Enough emptiness for a cutout. A photo with round corners has less than this.
    var isCutOut: Bool { empty > 0.01 }

    /// A quick look at the file, before the whole picture is read.
    static func mayBe(_ data: Data) -> Bool {
        guard let s = CGImageSourceCreateWithData(data as CFData, nil), let p = CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [CFString: Any] else { return false }
        return p[kCGImagePropertyHasAlpha] as? Bool == true
    }

    init?(_ image: CGImage) {
        guard ![.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo), let p = Pixels(image, side: 480) else { return nil }
        let w = p.w, h = p.h, there = (0..<w * h).map { p.rgba[$0 * 4 + 3] > 12 }
        // Gives each thing a number, by walking from every place to its neighbors.
        var owner = [Int](repeating: -1, count: w * h), sizes: [Int] = [], bounds: [(x: Int, y: Int, x2: Int, y2: Int)] = [], open: [Int] = []
        for start in there.indices where there[start] && owner[start] < 0 {
            let n = sizes.count; var size = 0, b = (x: start % w, y: start / w, x2: start % w, y2: start / w)
            owner[start] = n; open.append(start)
            while let i = open.popLast() {
                let x = i % w, y = i / w; size += 1; b = (min(b.x, x), min(b.y, y), max(b.x2, x), max(b.y2, y))
                for yy in max(y - 1, 0)...min(y + 1, h - 1) { for xx in max(x - 1, 0)...min(x + 1, w - 1) { let j = yy * w + xx; if there[j], owner[j] < 0 { owner[j] = n; open.append(j) } } }
            }
            sizes.append(size); bounds.append(b)
        }
        let sx = CGFloat(image.width) / CGFloat(w), sy = CGFloat(image.height) / CGFloat(h), all = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        // One step wider, so that a soft edge isn't cut off.
        func rect(_ b: (x: Int, y: Int, x2: Int, y2: Int)) -> CGRect { CGRect(x: CGFloat(b.x - 1) * sx, y: CGFloat(b.y - 1) * sy, width: CGFloat(b.x2 - b.x + 3) * sx, height: CGFloat(b.y2 - b.y + 3) * sy).integral.intersection(all) }
        let largest = sizes.max() ?? 0
        empty = Double(there.count { !$0 }) / Double(there.count)
        isSolid = !(0..<w * h).contains { p.rgba[$0 * 4 + 3] < 250 }
        // Dust from a careless cutout must not keep the empty space. A button or a lace does count.
        box = sizes.indices.filter { sizes[$0] * 500 >= largest }.map { rect(bounds[$0]) }.reduce(nil) { $0?.union($1) ?? $1 }
        things = sizes.indices.filter { sizes[$0] * 12 > largest }.map { Thing(box: rect(bounds[$0]), numbers: [$0]) }
        (self.w, self.h, self.owner) = (w, h, owner)
    }

    /// One thing alone. What reaches into its corner from another one is taken away.
    func only(_ t: Thing, of image: CGImage) -> CGImage? {
        guard let part = Pictures.part(image, t.box, side: max(image.width, image.height)),
              let c = CGContext(data: nil, width: part.width, height: part.height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let size = CGRect(x: 0, y: 0, width: part.width, height: part.height); c.draw(part, in: size)
        let sx = CGFloat(image.width) / CGFloat(w), sy = CGFloat(image.height) / CGFloat(h), others = Set(things.flatMap(\.numbers)).subtracting(t.numbers)
        for y in max(Int(t.box.minY / sy) - 1, 0)..<min(Int(t.box.maxY / sy) + 2, h) { for x in max(Int(t.box.minX / sx) - 1, 0)..<min(Int(t.box.maxX / sx) + 2, w) where others.contains(owner[y * w + x]) {
            // With the soft edge around it, but never something of the thing itself.
            for yy in max(y - 1, 0)...min(y + 1, h - 1) { for xx in max(x - 1, 0)...min(x + 1, w - 1) where !t.numbers.contains(owner[yy * w + xx]) {
                let r = CGRect(x: CGFloat(xx) * sx - t.box.minX, y: CGFloat(yy) * sy - t.box.minY, width: sx, height: sy)
                c.clear(CGRect(x: r.minX, y: size.height - r.maxY, width: r.width, height: r.height))
            } }
        } }
        return c.makeImage()
    }
}
