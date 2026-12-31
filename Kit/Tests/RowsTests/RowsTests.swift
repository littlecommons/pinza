import AppKit
import Drawings
import Model
import Rows
import SwiftUI
import Testing

/// Buttons in a row are laid out twice, once to measure and once to place. When the two disagree, a button lands on what comes below.
@MainActor struct RowsTests {
    private final class Seen { var row = CGRect.null, all: [CGRect] = [] }
    private struct Spots: PreferenceKey { static let defaultValue: [CGRect] = []; static func reduce(value: inout [CGRect], nextValue: () -> [CGRect]) { value += nextValue() } }
    private struct Space: PreferenceKey { static let defaultValue = CGRect.null; static func reduce(value: inout CGRect, nextValue: () -> CGRect) { value = value.union(nextValue()) } }

    /// Lays out boxes the way the pages do, and tells where they came to lie.
    private func lay(_ widths: [CGFloat], height: CGFloat = 44, page: CGFloat, spacing: CGFloat = 8) -> Seen {
        let seen = Seen()
        let view = VStack(alignment: .leading, spacing: 18) {
            FlowRow(spacing: spacing) {
                ForEach(widths.indices, id: \.self) { i in
                    Color.red.frame(width: widths[i], height: height).background(GeometryReader { g in Color.clear.preference(key: Spots.self, value: [g.frame(in: .global)]) })
                }
            }.background(GeometryReader { g in Color.clear.preference(key: Space.self, value: g.frame(in: .global)) })
            Color.blue.frame(width: 60, height: 44)
        }
        .padding(.horizontal, 18).frame(maxWidth: .infinity, alignment: .leading).frame(width: page, height: 900, alignment: .top)
        .onPreferenceChange(Spots.self) { v in MainActor.assumeIsolated { seen.all = v } }.onPreferenceChange(Space.self) { v in MainActor.assumeIsolated { seen.row = v } }
        let host = NSHostingView(rootView: view); host.frame = CGRect(x: 0, y: 0, width: page, height: 900); host.layoutSubtreeIfNeeded()
        return seen
    }

    /// The names under "by hand", for every kind of thing there is, on every width of phone and with letters up to the largest.
    @Test func wordsStayInTheirRowsToo() {
        let lists = Set(Form.all.map { Garments.handles($0.design).map(\.name) }); #expect(lists.count >= 8)
        for names in lists { for page in stride(from: 300, through: 460, by: 9.5) as StrideThrough<CGFloat> { for size in [15, 19, 28, 44] as [CGFloat] {
            let seen = Seen(), view = FlowRow {
                ForEach(names, id: \.self) { n in Text(n).font(.system(size: size)).padding(.horizontal, 14).padding(.vertical, 8).background(GeometryReader { g in Color.clear.preference(key: Spots.self, value: [g.frame(in: .global)]) }) }
            }.background(GeometryReader { g in Color.clear.preference(key: Space.self, value: g.frame(in: .global)) }).padding(.horizontal, 18).frame(maxWidth: .infinity, alignment: .leading).frame(width: page, height: 1600, alignment: .top)
                .onPreferenceChange(Spots.self) { v in MainActor.assumeIsolated { seen.all = v } }.onPreferenceChange(Space.self) { v in MainActor.assumeIsolated { seen.row = v } }
            let host = NSHostingView(rootView: view); host.frame = CGRect(x: 0, y: 0, width: page, height: 1600); host.layoutSubtreeIfNeeded()
            #expect(seen.all.count == names.count && seen.all.allSatisfy { seen.row.insetBy(dx: -1, dy: -1).contains($0) } && seen.row.width <= page - 35, "page \(page), letters \(size), \(names): \(seen.row)")
        } } }
    }
    @Test func nothingLiesOutsideItsRow() {
        var dice = SystemRandomNumberGenerator.Seeded(7), wrong: [String] = [], tried = 0
        for page in [320, 344, 375, 390, 393, 402, 430, 440, 744] as [CGFloat] {
            for n in 0..<200 {
                // Text is as wide as it is, in thirds or halves of a point, or anything.
                let grid: CGFloat = [3, 2, 7][n % 3], widths = (0..<Int.random(in: 2...8, using: &dice)).map { _ in (CGFloat.random(in: 44...230, using: &dice) * grid).rounded() / grid }
                let s = lay(widths, page: page); tried += 1
                #expect(s.all.count == widths.count)
                // A pixel of rounding is fine.
                if let out = s.all.first(where: { !s.row.insetBy(dx: -1, dy: -1).contains($0) }) { wrong.append("page \(page), \(widths): \(out) isn't in \(s.row)") }
                if s.all.indices.contains(where: { i in s.all.indices.contains { $0 > i && s.all[$0].insetBy(dx: 1, dy: 1).intersects(s.all[i]) } }) { wrong.append("page \(page), \(widths): on top of each other") }
            }
        }
        #expect(wrong.isEmpty, "\(wrong.count) of \(tried), such as \(wrong.first ?? "")")
    }
}

extension SystemRandomNumberGenerator {
    /// The same numbers every time.
    struct Seeded: RandomNumberGenerator { var s: UInt64; init(_ s: UInt64) { self.s = s }; mutating func next() -> UInt64 { s &+= 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }
}
