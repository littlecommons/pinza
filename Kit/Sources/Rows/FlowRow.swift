import SwiftUI

/// Puts its content in rows and starts a new one when it's full.
public struct FlowRow: Layout {
    var spacing: CGFloat
    public init(spacing: CGFloat = 8) { self.spacing = spacing }

    public struct Rows: Sendable { var width: CGFloat, points: [CGPoint], size: CGSize }
    /// What was measured since the content changed last. The same rows are placed: laying them out again in the measured width
    /// can come out a hair wider, and then the last button falls onto what is below.
    public func makeCache(subviews: Subviews) -> [Rows] { [] }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout [Rows]) -> CGSize {
        let r = rows(subviews, width: proposal.width ?? .infinity); cache.removeAll { $0.width == r.width }; cache.append(r); if cache.count > 6 { cache.removeFirst() }; return r.size
    }
    public func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout [Rows]) {
        let r = cache.last { $0.points.count == subviews.count && abs($0.size.width - b.width) < 1 && abs($0.size.height - b.height) < 1 } ?? rows(subviews, width: b.width + 0.5)
        for (s, p) in zip(subviews, r.points) { s.place(at: CGPoint(x: b.minX + p.x, y: b.minY + p.y), proposal: Self.room(r.width)) }
    }
    private static func room(_ width: CGFloat) -> ProposedViewSize { ProposedViewSize(width: width.isFinite ? width : nil, height: nil) }
    private func rows(_ subviews: Subviews, width: CGFloat) -> Rows {
        var x = 0.0, y = 0.0, row = 0.0, widest = 0.0, out: [CGPoint] = []
        for s in subviews {
            let z = s.sizeThatFits(Self.room(width))
            if x > 0, x + z.width > width { x = 0; y += row + spacing; row = 0 }
            out.append(CGPoint(x: x, y: y)); widest = max(widest, x + z.width); x += z.width + spacing; row = max(row, z.height)
        }
        return Rows(width: width, points: out, size: CGSize(width: min(widest, width), height: y + row))
    }
}
