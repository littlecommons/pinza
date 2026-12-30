import CoreGraphics
import Foundation
import Model
import Testing
@testable import Drawings

@Suite struct Drawing {
    @Test(arguments: Kind.allCases) func everyChoiceCanBeDrawn(_ k: Kind) {
        var cuts = [k.usualCut]
        for x in k.sleeves { for n in k.necks.isEmpty ? [nil] : k.necks.map(Optional.some) { for l in k.lengths.isEmpty ? [nil] : k.lengths.map(Optional.some) { cuts.append(Cut(sleeve: x, neck: n, length: l)) } } }
        for l in k.lengths { for f in k.fits.isEmpty ? [nil] : k.fits.map(Optional.some) { cuts.append(Cut(length: l, fit: f)) } }
        for f in k.fronts { cuts.append(Cut(front: f)) }
        for c in cuts { let s = Garments.sketch(Piece(k, cut: c)); #expect(s.layers.count > 1); #expect(s.box.width > 10 && s.box.height > 8 && s.box.width < 92 && s.box.height < 175, "\(k) \(s.box)") }
        for p in k.patterns { #expect(Garments.sketch(Piece(k, pattern: p)).layers.count > 1) }
    }
    @Test func choicesShow() {
        // Whatever can be chosen must change the drawing, or it shouldn't be offered.
        func bytes(_ p: Piece) -> Data? { Garments.image(Garments.sketch(p), group: p.type.group, scale: 2, hung: false)?.dataProvider?.data as Data? }
        for k in Kind.allCases {
            func check<T>(_ all: [T], _ set: (inout Cut, T) -> Void) { let made = all.map { x in var c = k.usualCut; set(&c, x); return bytes(Piece(k, cut: c)) }; #expect(Set(made).count == all.count, "\(k) \(T.self)") }
            check(k.sleeves) { $0.sleeve = $1 }; check(k.necks) { $0.neck = $1 }; check(k.lengths) { $0.length = $1 }; check(k.fits) { $0.fit = $1 }; check(k.fronts) { $0.front = $1 }
            #expect(Set(k.patterns.map { bytes(Piece(k, colors: [.named("cream"), .named("rust")], pattern: $0)) }).count == k.patterns.count, "\(k) patterns")
        }
    }
    @Test func outfitsLieApart() {
        let kinds: [[Kind]] = [[.tshirt, .jeans, .sneakers], [.dress, .boots, .hat, .bag, .jewelry], [.shirt, .knitwear, .trousers, .coat, .scarf, .shoes, .belt, .watch, .socks, .underwear, .gloves], [.shoes], [.coat], [.hat, .bag], [], Kind.allCases]
        for k in kinds {
            let p = k.map { Piece($0) }, f = FlatLay(p)
            #expect(f.spots.count == p.count); #expect(Set(f.spots.map(\.id)) == Set(p.map(\.id)))
            for s in f.spots { #expect(s.rect.minX >= -0.01 && s.rect.minY >= -0.01 && s.rect.maxX <= f.size.width + 0.01 && s.rect.maxY <= f.size.height + 0.01) }
            let small = p.filter { !$0.type.group.hangs }.compactMap { x in f.spots.first { $0.id == x.id }?.rect }
            for (i, a) in small.enumerated() { for b in small[(i + 1)...] { #expect(!a.insetBy(dx: 0.1, dy: 0.1).intersects(b)) } }
        }
    }
}
