import Drawings
import Model
import SwiftUI

/// Draws pieces once for each size and keeps the pictures, so that long rails scroll easily.
enum Painter {
    nonisolated private final class Key: NSObject {
        let look: Look, scale: Int, hung: Bool
        init(_ l: Look, _ s: Int, _ h: Bool) { look = l; scale = s; hung = h }
        override var hash: Int { var h = Hasher(); h.combine(look); h.combine(scale); h.combine(hung); return h.finalize() }
        override func isEqual(_ o: Any?) -> Bool { (o as? Key).map { $0.look == look && $0.scale == scale && $0.hung == hung } ?? false }
    }
    private static let cache: NSCache<Key, UIImage> = { let c = NSCache<Key, UIImage>(); c.totalCostLimit = 120_000_000; return c }()
    private static var sketches: [Look: Sketch] = [:]

    static func sketch(_ l: Look) -> Sketch {
        if let s = sketches[l] { return s }
        if sketches.count > 800 { sketches = [:] }
        let s = Garments.sketch(l); sketches[l] = s; return s
    }
    /// A square of fabric, for choosing one.
    static func cloth(_ p: Paint, side: CGFloat, pixels: CGFloat) -> UIImage {
        let key = "\(p.hashValue) \(side) \(pixels)"; if let i = cloths[key] { return i }
        let i = Garments.cloth(p, side: Int(side * pixels)).map { UIImage(cgImage: $0, scale: pixels, orientation: .up) } ?? UIImage(); if cloths.count > 300 { cloths = [:] }; cloths[key] = i; return i
    }
    private static var cloths: [String: UIImage] = [:]
    static func image(_ l: Look, scale: CGFloat, hung: Bool, pixels: CGFloat) -> UIImage {
        let key = Key(l, Int((scale * pixels * 50).rounded()), hung)
        if let b = cache.object(forKey: key) { return b }
        guard let c = Garments.image(sketch(l), group: l.type.group, scale: scale * pixels, hung: hung) else { return UIImage() }
        let i = UIImage(cgImage: c, scale: pixels, orientation: .up); cache.setObject(i, forKey: key, cost: c.width * c.height * 4); return i
    }
}

/// How large things are in the closet, in points for each centimeter.
enum Measure {
    static func scale(_ g: Shelf) -> CGFloat { switch g { case .tops: 1.55; case .layers: 1.35; case .bottoms: 1.3; case .whole: 1.15; case .shoes: 2.5; case .accessories: 2.3; case .underneath: 2.1 } }
    /// The space of the piece itself, without its hanger, in centimeters.
    static func box(_ p: Piece) -> CGSize {
        let b = Painter.sketch(Look(p)).box
        guard p.showsPhoto, let photo = p.photo else { return b.size }
        // As much of the closet as the drawing takes, in the shape of the photo.
        let area = b.width * b.height * 0.92, a = min(max(photo.shownAspect, 0.3), 3); return CGSize(width: (area * a).squareRoot(), height: (area / a).squareRoot())
    }
}

/// A piece as it is, drawn or photographed, at a scale.
struct PieceView: View {
    let piece: Piece
    var scale: CGFloat
    @Environment(\.displayScale) private var pixels
    var body: some View {
        let s = Measure.box(piece)
        Group {
            if piece.showsPhoto, let photo = piece.photo { PhotoView(id: photo.shown, isCut: photo.isCut) }
            else { Image(uiImage: Painter.image(Look(piece), scale: scale, hung: false, pixels: pixels)).resizable() }
        }
        .frame(width: s.width * scale, height: s.height * scale).accessibilityHidden(true)
    }
}

/// Fits a piece into a space, whatever its real size.
struct FittedPiece: View {
    let piece: Piece
    var limit: CGFloat = .infinity
    var body: some View {
        GeometryReader { g in let s = Measure.box(piece); PieceView(piece: piece, scale: min(g.size.width / s.width, g.size.height / s.height, limit)).frame(width: g.size.width, height: g.size.height) }
    }
}

struct PhotoView: View {
    /// A picture is read again when a larger one is needed.
    private struct Wanted: Equatable { let id: UUID, size: Int }
    let id: UUID
    let isCut: Bool
    @Environment(Library.self) private var library
    @State private var image: UIImage?
    var body: some View {
        GeometryReader { g in
            let side = max(g.size.width, g.size.height), i = image ?? library.known(id, side: side)
            ZStack {
                if let i { Image(uiImage: i).resizable().aspectRatio(contentMode: isCut ? .fit : .fill).frame(width: g.size.width, height: g.size.height).clipShape(.rect(cornerRadius: isCut ? 0 : min(side * 0.05, 12))) } else if !isCut { RoundedRectangle(cornerRadius: 6).fill(.deep) }
            }
            .task(id: Wanted(id: id, size: Library.step(side))) { if let new = await library.picture(id, side: side) { image = new } }
        }
    }
}

/// A piece on its hanger. What isn't there is a hanger with its shadow.
struct HungPiece: View {
    let piece: Piece
    var scale: CGFloat
    var isAway = false
    @Environment(\.displayScale) private var pixels
    static let hook: CGFloat = 17

    /// The space with the hanger, in centimeters.
    static func size(_ p: Piece) -> CGSize { let b = Measure.box(p); return p.type.group.hangs ? CGSize(width: max(b.width, 34), height: b.height + top(p)) : b }
    /// From the top of the hook to the top of the piece.
    static func top(_ p: Piece) -> CGFloat { p.showsPhoto ? 11 : max(hook + Painter.sketch(Look(p)).box.minY, 2) }

    var body: some View {
        let s = Self.size(piece)
        ZStack(alignment: .top) {
            if piece.type.group.hangs { Hanger(group: piece.showsPhoto ? .tops : piece.type.group, scale: scale, part: piece.showsPhoto ? .hook : .behind) }
            PieceView(piece: piece, scale: scale).padding(.top, piece.type.group.hangs ? Self.top(piece) * scale : 0).opacity(isAway ? 0.22 : 1)
            if piece.type.group == .bottoms, !piece.showsPhoto { Hanger(group: .bottoms, scale: scale, part: .front) }
        }
        .frame(width: s.width * scale, height: s.height * scale, alignment: .top)
    }
}

struct Hanger: View {
    enum Part { case behind, front, hook }
    let group: Shelf
    let scale: CGFloat
    var part = Part.behind
    var body: some View {
        let parts = Garments.hanger(for: group), layers = part == .front ? parts.front : part == .hook ? Array(parts.behind.prefix(1)) : parts.behind
        Canvas { c, size in
            c.withCGContext { g in g.translateBy(x: size.width / 2, y: HungPiece.hook * scale); g.scaleBy(x: scale, y: scale); Sketch(layers: layers, box: CGRect(x: 0, y: 0, width: 1, height: 1)).paint(in: g) }
        }
        .frame(width: 46 * scale, height: 27 * scale).accessibilityHidden(true)
    }
}

/// An outfit laid out as on a bed, in whatever space there is.
struct OutfitView: View {
    let pieces: [Piece]
    /// What a touch on a piece does. Without it the whole is one picture.
    var limit: CGFloat = .infinity
    var onTap: ((Piece) -> Void)?
    var body: some View {
        GeometryReader { g in
            let lay = FlatLay(pieces) { $0.showsPhoto ? $0.photo.map { CGFloat($0.shownAspect) } : nil }
            let s = min(g.size.width / lay.size.width, g.size.height / lay.size.height, limit), dx = (g.size.width - lay.size.width * s) / 2, dy = (g.size.height - lay.size.height * s) / 2
            ZStack(alignment: .topLeading) {
                ForEach(lay.spots) { spot in
                    if let p = pieces.first(where: { $0.id == spot.id }) {
                        let b = Measure.box(p), v = PieceView(piece: p, scale: min(spot.rect.width / b.width, spot.rect.height / b.height) * s).frame(width: spot.rect.width * s, height: spot.rect.height * s)
                        Group { if let onTap { Button { onTap(p) } label: { v.contentShape(.rect) }.buttonStyle(.plain).accessibilityLabel(p.title) } else { v } }
                            .offset(x: dx + spot.rect.minX * s, y: dy + spot.rect.minY * s).transition(.scale(scale: 0.8).combined(with: .opacity))
                    }
                }
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
        }
        .accessibilityElement(children: onTap == nil ? .ignore : .contain).accessibilityLabel(pieces.map(\.title).joined(separator: ", "))
    }
}
