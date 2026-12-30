import CoreGraphics
import Foundation
import Model

/// Lays an outfit out the way people do on a bed: tops over bottoms in the middle, layers on the left,
/// small things on the right and shoes at the bottom. In centimeters, so everything keeps its real size.
public struct FlatLay: Sendable {
    public struct Spot: Sendable, Identifiable { public let id: UUID; public var rect: CGRect }
    /// From the back to the front.
    public private(set) var spots: [Spot] = []
    public private(set) var size = CGSize(width: 1, height: 1)

    /// `aspect` is width over height where a photo replaces the drawing.
    public init(_ pieces: [Piece], aspect: (Piece) -> CGFloat? = { _ in nil }) {
        func space(_ p: Piece) -> CGSize {
            let b = Garments.sketch(p).box, k: CGFloat = p.type.group.hangs ? 1 : 1.2
            guard let a = aspect(p), a > 0 else { return CGSize(width: b.width * k, height: b.height * k) }
            // As much fabric as the drawing has, in the shape of the photo.
            let area = b.width * b.height * k * k; return CGSize(width: (area * a).squareRoot(), height: (area / a).squareRoot())
        }
        let tops = pieces.filter { $0.type.group == .tops }, whole = pieces.filter { $0.type.group == .whole }, bottoms = pieces.filter { $0.type.group == .bottoms }
        let main = whole.first ?? tops.first
        let side = (whole + tops).filter { $0.id != main?.id }, left = side + pieces.filter { $0.type.group == .layers }
        let shoes = pieces.filter { $0.type.group == .shoes }, small = pieces.filter { [.accessories, .underneath].contains($0.type.group) }
        var back: [Spot] = [], front: [Spot] = []

        // The middle.
        var y: CGFloat = 0, middle = CGRect.null
        for (n, p) in ([main].compactMap { $0 } + bottoms).enumerated() {
            let s = space(p); if n == 1 { y -= min(9, s.height * 0.1) }
            // More than one pair of trousers lies beside the first.
            let x: CGFloat = n > (main == nil ? 0 : 1) ? middle.maxX - 8 : -s.width / 2
            let r = CGRect(x: x, y: n > (main == nil ? 0 : 1) ? back.last!.rect.minY + 4 : y, width: s.width, height: s.height)
            if p.id == main?.id { front.append(.init(id: p.id, rect: r)) } else { back.append(.init(id: p.id, rect: r)) }
            if n <= (main == nil ? 0 : 1) { y = r.maxY }
            middle = middle.union(r)
        }
        // The left: each further out and behind the one before.
        var edge = middle.isNull ? 0 : (front.first?.rect ?? middle).minX, wide = CGRect.null
        for (n, p) in left.enumerated() {
            let s = space(p), r = CGRect(x: edge + (n == 0 && middle.isNull ? 0 : min(14, s.width * 0.22)) - s.width, y: CGFloat(n) * 7 + (middle.isNull ? 0 : 3), width: s.width, height: s.height)
            back.insert(.init(id: p.id, rect: r), at: 0); edge = r.minX + s.width * 0.2; wide = wide.union(r)
        }
        // The right: small things from the top, shoes from the bottom, in as many columns as it takes.
        let height = max(middle.isNull ? 0 : middle.maxY, wide.isNull ? 0 : wide.maxY, 60)
        let start = max(middle.isNull ? 0 : middle.maxX, wide.isNull ? 0 : wide.maxX) + (middle.isNull && wide.isNull ? 0 : 4)
        var x = start, down: CGFloat = 0, column: CGFloat = 0
        for p in small + shoes.reversed() {
            let s = space(p)
            if down > 0, down + s.height > height { x += column + 4; down = 0; column = 0 }
            front.append(.init(id: p.id, rect: CGRect(x: x, y: down, width: s.width, height: s.height)))
            down += s.height + 5; column = max(column, s.width)
        }
        // Shoes go where feet are, when their column has room.
        if let last = front.last, shoes.contains(where: { $0.id == last.id }) {
            let ids = Set(shoes.map(\.id)), rest = height - last.rect.maxY
            if rest > 0 { for i in front.indices where ids.contains(front[i].id) && front[i].rect.minX == last.rect.minX { front[i].rect.origin.y += rest } }
        }
        let all = back + front, b = all.reduce(CGRect.null) { $0.union($1.rect) }
        guard !b.isNull else { return }
        spots = all.map { .init(id: $0.id, rect: $0.rect.offsetBy(dx: -b.minX, dy: -b.minY)) }
        size = b.size
    }
}
