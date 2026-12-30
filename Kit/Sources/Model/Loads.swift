import Foundation

/// Pieces that can be washed together, and why.
public struct Load: Identifiable, Hashable, Sendable {
    public enum Lane: String, CaseIterable, Sendable { case whites, colors, darks, hand, dryClean, wipe
        public var name: String { switch self { case .whites: "whites"; case .colors: "colors"; case .darks: "darks"; case .hand: "by hand"; case .dryClean: "dry cleaning"; case .wipe: "not in the machine" } }
        public var method: Wash.Method { switch self { case .hand, .wipe: .hand; case .dryClean: .dryClean; default: .machine } }
    }
    public var id: Lane { lane }
    public let lane: Lane
    public let pieces: [Piece]
    /// The warmest that every piece in it can take, when their labels say so.
    public let degrees: Int?
    /// How many of the pieces don't say how they are washed.
    public let unknown: Int

    static func lane(for p: Piece) -> Lane {
        if p.care.wash == .no { return p.care.clean == .no ? .wipe : .dryClean }
        if p.care.wash == .hand { return .hand }
        if p.care.wash == nil {
            if p.care.clean == .yes { return .dryClean }
            if [.shoes, .heels, .boots, .sandals, .bag, .backpack, .belt, .hat, .glasses, .jewelry, .watch, .tie].contains(p.type) { return .wipe }
            let m = (p.material ?? "").lowercased()
            if ["wool", "silk", "cashmere", "mohair", "alpaca", "lana", "seda", "cachemir"].contains(where: m.contains) { return .hand }
        }
        let tints = p.pattern == .plain ? [p.color] : [p.color, p.second]
        let light = tints.map(\.lightness)
        // One dark or strong color can stain a white load, so a mixed piece goes with the colors.
        if zip(tints, light).allSatisfy({ $1 > 86 && $0.chroma < 18 }) { return .whites }
        if light[0] < 42 { return .darks }
        return .colors
    }

    public static func suggest(_ pieces: [Piece]) -> [Load] {
        let lanes = Dictionary(grouping: pieces, by: lane)
        return Lane.allCases.compactMap { l in
            guard let p = lanes[l], !p.isEmpty else { return nil }
            let known = p.compactMap { $0.care.wash?.degrees }
            return Load(lane: l, pieces: p, degrees: l.method == .machine ? known.min() : nil, unknown: l.method == .machine ? p.count - known.count : 0)
        }
    }
}
