import CoreGraphics
import Drawings
import Foundation
import ImageIO
import Model
import Storage
import Testing
import UniformTypeIdentifiers
@testable import Exchange

private func photo(_ pieces: [Piece], paper: Tint = Tint(hex: 0xE9E4DA), gps: Bool = false) -> Data {
    let w = 900 * max(pieces.count, 1), h = 1100, c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    c.setFillColor(CGColor(srgbRed: paper.red, green: paper.green, blue: paper.blue, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: w, height: h)); c.translateBy(x: 0, y: CGFloat(h)); c.scaleBy(x: 1, y: -1)
    for (n, p) in pieces.enumerated() { Garments.sketch(p).draw(in: c, rect: CGRect(x: 900 * n + 130, y: 130, width: 640, height: 840)) }
    let out = NSMutableData(), d = CGImageDestinationCreateWithData(out, UTType.jpeg.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(d, c.makeImage()!, gps ? [kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 41.4, kCGImagePropertyGPSLatitudeRef: "N", kCGImagePropertyGPSLongitude: 2.2, kCGImagePropertyGPSLongitudeRef: "E"]] as CFDictionary : nil); CGImageDestinationFinalize(d); return out as Data
}
private func properties(_ d: Data) -> [CFString: Any] { CGImageSourceCreateWithData(d as CFData, nil).flatMap { CGImageSourceCopyPropertiesAtIndex($0, 0, nil) as? [CFString: Any] } ?? [:] }

@Suite struct Files {
    private func closet() -> Parcel {
        var p = Piece(.tshirt, name: "=1+1, \"best\""), q = Piece(.jeans); p.photo = Photo(original: UUID()); q.price = 60; q.created = .now.addingTimeInterval(1)
        var c = Closet(pieces: [p, q], outfits: [Outfit(pieces: [p.id, q.id])], trips: [Trip(name: "sea")]); c.setup.washAfter["jeans"] = 9
        c.days = [DayLog(day: Day("2026-12-01")!, worn: [.init(piece: p.id), .init(piece: q.id)], note: "rain")]; c.washes = [Wash(entries: [.init(piece: p.id)])]
        return Parcel(closet: c, pictures: [p.photo!.original: Pictures.prepare(photo([p]))!])
    }
    @Test func thereAndBack() throws {
        let one = closet(), file = try one.file(), two = try Parcel(file: file)
        #expect(two.closet.pieces.map(\.id) == one.closet.pieces.map(\.id)); #expect(two.pictures == one.pictures); #expect(two.unreadable == 0 && two.missingPictures == 0); #expect(two.closet.setup.washAfter == ["jeans": 9])
        #expect(two.plan(into: Closet()).new.count == 7); let same = two.plan(into: two.closet); #expect(same.isEmpty && same.same == 7)
        #expect(one.csv.contains("\"'=1+1, \"\"best\"\"\"")); #expect(one.csv.split(separator: "\r\n").count == 3)
    }
    /// Drawings from the editor travel whole, together with what version 1.0 (2) reads.
    @Test func drawingsTravel() throws {
        var d = Form.named("hoodie")!.design; #expect(d.read("body=olive/fleece/tartan(cream,red)*1.4@20 !text(10) hem:ribbed").isEmpty); d.pulls["hem"] = Pull(x: 3, y: -2)
        let p = Piece(d, name: "drawn"), one = Parcel(closet: Closet(pieces: [p, Piece(.hat)]), pictures: [:]), two = try Parcel(file: one.file())
        #expect(two.closet.pieces.first { $0.id == p.id }?.design == d); #expect(two.closet.pieces.first { $0.type == .hat }?.design == nil); #expect(two.closet.pieces.first { $0.id == p.id }?.type == .sweatshirt)
        #expect(two.plan(into: two.closet).isEmpty)
    }
    @Test func nothingIsReplacedWithoutAsking() throws {
        let theirs = try Parcel(file: closet().file()); var mine = theirs.closet; mine.pieces[0].name = "mine"; mine.pieces.remove(at: 1)
        let other = Piece(.hat); mine.pieces.append(other); mine.days = [DayLog(day: Day("2026-12-01")!, worn: [.init(piece: other.id)], note: "sun")]
        let plan = theirs.plan(into: mine); #expect(plan.count(.piece) == 1 && plan.different.count == 1 && plan.joined.count == 1)
        #expect(plan.joined[0].worn.count == 3 && plan.joined[0].note == "sun\nrain"); #expect(plan.joined[0].id == mine.days[0].id)
        #expect(try theirs.changes(plan, takingTheirs: false).count == 2); #expect(try theirs.changes(plan, takingTheirs: true).count == 4)
    }
    @Test func badFiles() throws {
        #expect(throws: Parcel.Trouble.notACloset) { try Parcel(file: Data("hello".utf8)) }; #expect(throws: Parcel.Trouble.notACloset) { try Parcel(file: Data(#"{"format":"x","version":1,"made":"2026-12-01T10:00:00Z"}"#.utf8)) }
        #expect(throws: Parcel.Trouble.newerVersion) { try Parcel(file: Data(#"{"format":"little commons closet","version":2,"made":"2026-12-01T10:00:00Z"}"#.utf8)) }
        let half = try closet().file(); #expect(throws: Parcel.Trouble.damaged) { try Parcel(file: half.prefix(half.count / 2)) }
        let broken = try Parcel(file: Data(#"{"format":"little commons closet","version":1,"made":"2026-12-01T10:00:00Z","pieces":[{"type":"spacesuit"}]}"#.utf8)); #expect(broken.unreadable == 1)
    }
}

/// A picture without a background, written as a PNG and read again from the file.
private func png(_ w: Int, _ h: Int, _ paint: (CGContext) -> Void) -> Data {
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x: 0, y: CGFloat(h)); c.scaleBy(x: 1, y: -1); paint(c)
    let out = NSMutableData(), d = CGImageDestinationCreateWithData(out, UTType.png.identifier as CFString, 1, nil)!; CGImageDestinationAddImage(d, c.makeImage()!, nil); CGImageDestinationFinalize(d); return out as Data
}
private func wear(_ c: CGContext, _ k: Kind, _ color: String, _ r: CGRect) { c.beginTransparencyLayer(auxiliaryInfo: nil); Garments.sketch(Piece(k, colors: [.named(color)])).draw(in: c, rect: r); c.endTransparencyLayer() }
private func open(_ d: Data) -> CGImage { CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithData(d as CFData, nil)!, 0, nil)! }
/// The picture on a color, as it is seen in the app.
private func seen(_ i: CGImage, on g: CGFloat, w: Int, h: Int) -> [UInt8] {
    var b = [UInt8](repeating: 0, count: w * h * 4)
    b.withUnsafeMutableBytes { let c = CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; let r = CGRect(x: 0, y: 0, width: w, height: h); c.setFillColor(CGColor(srgbRed: g, green: g, blue: g, alpha: 1)); c.fill(r); c.interpolationQuality = .high; c.draw(i, in: r) }
    return b
}

/// Pictures that come with a see-through background are cut out already.
@Suite(.serialized) struct SeeThroughPictures {
    private let soft = png(1200, 1400) { c in c.setShadow(offset: .zero, blur: 40, color: CGColor(srgbRed: 0.75, green: 0.15, blue: 0.12, alpha: 0.9)); wear(c, .tshirt, "red", CGRect(x: 200, y: 200, width: 800, height: 1000)) }
    private func corners(_ i: CGImage) -> [UInt8] { let p = Pixels(i, side: 200)!; return [0, p.w - 1, (p.h - 1) * p.w, p.w * p.h - 1].map { p.rgba[$0 * 4 + 3] } }

    @Test func softEdgesStayAsTheyWere() throws {
        let s = try #require(Seeing.look(at: soft)); #expect(s.cutout == s.original); #expect(s.colors.first?.family == .red); #expect(s.things == 1)
        let kept = open(s.original); #expect(corners(kept).allSatisfy { $0 < 8 })
        // The same as the file it came from, on light and on dark: no box, no pale edge.
        let from = open(soft), box = SeeThrough(Pictures.part(from, SeeThrough(from)!.box!)!)!.box!.offsetBy(dx: SeeThrough(from)!.box!.minX, dy: SeeThrough(from)!.box!.minY), cropped = from.cropping(to: box)!
        #expect(abs(Double(cropped.width) / Double(cropped.height) - Double(kept.width) / Double(kept.height)) < 0.01)
        for g in [1.0, 0.1] {
            let a = seen(cropped, on: g, w: 300, h: 360), b = seen(kept, on: g, w: 300, h: 360), far = zip(a, b).map { abs(Int($0) - Int($1)) }
            #expect(Double(far.reduce(0, +)) / Double(far.count) < 2, "on \(g)"); #expect(far.sorted()[far.count * 999 / 1000] < 24, "on \(g): \(far.max()!)")
        }
    }
    @Test func emptySpaceGoesAndThePieceStaysSharp() throws {
        let s = try #require(Seeing.look(at: png(3000, 4000) { wear($0, .jeans, "black", CGRect(x: 2300, y: 3000, width: 420, height: 700)) }))
        let i = open(s.original); #expect(i.height > 660 && i.height < 740, "\(i.width) x \(i.height)"); #expect(s.kind.map { [.jeans, .trousers].contains($0) } ?? false, "\(s.kind as Any)"); #expect(s.colors.first?.family == .black)
        // Dust far away doesn't bring the empty space back.
        let dusty = try #require(Seeing.look(at: png(3000, 4000) { c in wear(c, .jeans, "black", CGRect(x: 1300, y: 1500, width: 900, height: 1500)); c.setFillColor(CGColor(gray: 0, alpha: 1)); c.fill(CGRect(x: 20, y: 20, width: 6, height: 6)) }))
        #expect(open(dusty.original).width < 900)
    }
    @Test func aSolidPNGIsAnOrdinaryPhoto() throws {
        let d = png(1000, 1200) { c in c.setFillColor(CGColor(srgbRed: 0.9, green: 0.88, blue: 0.84, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: 1000, height: 1200)); wear(c, .knitwear, "forest", CGRect(x: 120, y: 120, width: 760, height: 960)) }
        #expect(properties(d)[kCGImagePropertyHasAlpha] as? Bool == true)
        let s = try #require(Seeing.look(at: d)); #expect(s.original.starts(with: [0xFF, 0xD8])); #expect(s.cutout != nil && s.cutout != s.original); #expect(s.colors.first?.family == .green)
    }
    @Test func roundCornersAreNotACutout() throws {
        let d = png(1000, 1200) { c in c.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: 1000, height: 1200), cornerWidth: 60, cornerHeight: 60, transform: nil)); c.clip(); c.setFillColor(CGColor(gray: 0.9, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: 1000, height: 1200)); wear(c, .tshirt, "red", CGRect(x: 120, y: 120, width: 760, height: 960)) }
        let s = try #require(Seeing.look(at: d)); #expect(corners(open(s.original)).allSatisfy { $0 < 128 }, "black corners"); #expect(s.cutout != s.original)
    }
    @Test func colorsAndKindsWithoutTheEmptyPart() throws {
        for (k, color, group) in [(Kind.dress, "white", Tint.named("white").family), (.tshirt, "black", Tint.named("black").family), (.skirt, "burgundy", Tint.named("burgundy").family)] {
            let s = try #require(Seeing.look(at: png(1000, 1300) { wear($0, k, color, CGRect(x: 60, y: 60, width: 880, height: 1180)) })); #expect(s.colors.first?.family == group, "\(color) looked like \(s.colors.map(\.name))"); print("kinds see-through", k, s.kind as Any)
        }
        // Thin fabric that lets everything through a little.
        let thin = try #require(Seeing.look(at: png(800, 1000) { c in c.setAlpha(0.5); wear(c, .scarf, "red", CGRect(x: 60, y: 60, width: 680, height: 880)) })); #expect(thin.colors.first?.family == .red)
        #expect(Seeing.look(at: png(400, 400) { _ in }) == nil)
    }
    /// Many at once used to wait for each other forever.
    @Test(.timeLimit(.minutes(1))) func aPageFullOfThem() async throws {
        let d = try #require(Seeing.look(at: soft)).original
        let n = await withTaskGroup(of: Bool.self) { g in for i in 0..<200 { g.addTask { await Pictures.read(d, side: [160, 320, 640][i % 3]) != nil } }; return await g.reduce(0) { $0 + ($1 ? 1 : 0) } }
        #expect(n == 200)
    }
    @Test func severalInOne() throws {
        let d = png(2000, 1200) { c in wear(c, .shirt, "light blue", CGRect(x: 60, y: 100, width: 800, height: 1000)); wear(c, .skirt, "burgundy", CGRect(x: 1100, y: 100, width: 800, height: 1000)) }
        #expect(Seeing.look(at: d)?.things == 2)
        let two = Seeing.split(d); #expect(two.count == 2); #expect(two.map { $0.colors.first?.family } == [.blue, Tint.named("burgundy").family]); #expect(two.allSatisfy { corners(open($0.original)).allSatisfy { $0 < 8 } })
        // One reaches into the corner of the other.
        let near = Seeing.split(png(1200, 1200) { c in c.setFillColor(CGColor(srgbRed: 0.8, green: 0.1, blue: 0.1, alpha: 1)); c.fill(CGRect(x: 100, y: 100, width: 200, height: 900)); c.fill(CGRect(x: 100, y: 100, width: 900, height: 200)); c.setFillColor(CGColor(srgbRed: 0.1, green: 0.2, blue: 0.8, alpha: 1)); c.fill(CGRect(x: 500, y: 500, width: 600, height: 600)) })
        #expect(near.count == 2); #expect(near.map(\.colors.count) == [1, 1], "\(near.map { $0.colors.map(\.name) })")
    }
    @Test func outAndInAgain() throws {
        let s = try #require(Seeing.look(at: soft)); var p = Piece(.tshirt); let id = UUID(); p.photo = Photo(original: id, cutout: id, aspect: Pictures.aspect(s.original), cutoutAspect: Pictures.aspect(s.original)); p.showsPhoto = true
        #expect(p.pictures == [id] && p.photo!.isCut && !p.photo!.hasBoth)
        let back = try Parcel(file: Parcel(closet: Closet(pieces: [p]), pictures: [id: s.original]).file()); #expect(back.pictures == [id: s.original]); #expect(back.closet.pieces[0].photo == p.photo && back.missingPictures == 0); #expect(back.closet.pieces[0].photo!.shown == id)
        // One that is too large for a closet is made smaller, and still has no background.
        let large = try #require(Pictures.checked(png(3000, 3600) { wear($0, .tshirt, "red", CGRect(x: 300, y: 300, width: 2400, height: 3000)) })); #expect(corners(open(large)).allSatisfy { $0 < 8 }); #expect(open(large).height == Pictures.side)
    }
}

@Suite(.serialized) struct Photos {
    @Test func theyLoseTheirPlaceAndSize() throws {
        let raw = photo([Piece(.dress), Piece(.dress)], gps: true); #expect(properties(raw)[kCGImagePropertyGPSDictionary] != nil)
        let small = Pictures.prepare(raw)!, p = properties(small); #expect(p[kCGImagePropertyGPSDictionary] == nil); #expect(max(p[kCGImagePropertyPixelWidth] as! Int, p[kCGImagePropertyPixelHeight] as! Int) == Pictures.side)
        #expect(properties(Pictures.checked(raw)!)[kCGImagePropertyGPSDictionary] == nil)
        #expect(Pictures.prepare(Data("no".utf8)) == nil)
    }
    @Test func colorsOfAPiece() throws {
        for name in ["red", "navy", "white", "mustard", "forest", "black"] {
            let i = Garments.image(Garments.sketch(Piece(.knitwear, colors: [.named(name)])), group: .tops, scale: 6, hung: false)!, c = Pixels(i, side: 72)!.colors(onlyMiddle: false)
            #expect(c.first?.family == Tint.named(name).family, "\(name) looked like \(c.first?.name ?? "nothing")")
        }
        let s = Garments.image(Garments.sketch(Piece(.tshirt, colors: [.named("white"), .named("navy")], pattern: .stripes)), group: .tops, scale: 6, hung: false)!, c = Pixels(s, side: 72)!.colors(onlyMiddle: false)
        #expect(Set(c.map(\.family)) == [.white, .blue], "\(c.map(\.name))")
    }
    @Test func kindsFromAnOutline() {
        for (k, g) in [(Kind.jeans, [Kind.trousers]), (.shorts, [.shorts]), (.tshirt, [.tshirt]), (.dress, [.dress]), (.skirt, [.skirt]), (.sneakers, [.shoes]), (.knitwear, [.knitwear, .tshirt])] as [(Kind, [Kind])] {
            let i = Garments.image(Garments.sketch(Piece(k)), group: k.group, scale: 6, hung: false)!, found = Pixels(i, side: 96)!.kind
            #expect(found.map(g.contains) ?? false, "\(k) looked like \(found?.name ?? "nothing")")
        }
    }
    @Test func cutsOutAndSplits() throws {
        let one = try #require(Seeing.look(at: photo([Piece(.tshirt, colors: [.named("red")])]))); #expect(one.colors.first?.family == .red); #expect(one.cutout != nil)
        if let c = one.cutout { let p = properties(c); #expect(p[kCGImagePropertyHasAlpha] as? Bool == true); #expect(c.count < 900_000) }
        let two = Seeing.split(photo([Piece(.tshirt, colors: [.named("red")]), Piece(.jeans)])); #expect(two.count == 2); #expect(two.map { $0.colors.first?.family } == [.red, .blue]); print("kinds", one.kind as Any, two.map(\.kind))
    }
}
