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
