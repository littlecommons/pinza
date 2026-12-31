import Drawings
import Model
import SwiftUI

/// A drawing being made: what it is now, what it was before, and which part is in hand.
@Observable final class Workbench: Hashable {
    nonisolated static func == (a: Workbench, b: Workbench) -> Bool { a === b }
    nonisolated func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }

    enum Side: String, CaseIterable { case shape, color, fabric, pattern }
    private(set) var design: Design
    private(set) var sketch: Sketch
    private(set) var hangs: Bool
    private var past: [Design] = []
    private var next: [Design] = []
    /// Going on with the same change, such as dragging, is one step.
    private var last: String?
    /// Whether anything was changed since it came here.
    var isTouched: Bool { !past.isEmpty }

    var area: String { didSet { if area != oldValue { settle() } } }
    var part = Part.body
    var side = Side.shape
    /// Goes up when a part was touched, so that the drawing shows which one.
    var touches = 0
    var print: UUID?
    var handle: String?
    var oneSide = false
    var draws = false
    /// The color a finger draws with. Another color begins another drawing.
    var pen = Tint.named("red")
    /// Somebody is writing, and the keyboard needs the room.
    var types = false

    init(_ d: Design) { design = d; hangs = Self.hangs(d); sketch = Garments.sketch(d, hangs: Self.hangs(d)); area = d.family.areas[0].id }
    private static func hangs(_ d: Design) -> Bool { Form.named(d.form)?.kind.group.hangs ?? false }
    var piece: Piece { Piece(design, name: nil, created: .distantPast) }

    var canUndo: Bool { !past.isEmpty }
    var canRedo: Bool { !next.isEmpty }
    func undo() { guard let d = past.popLast() else { return }; next.append(design); show(d) }
    func redo() { guard let d = next.popLast() else { return }; past.append(design); show(d) }
    /// `step` names a change that goes on: a color being mixed, a print being moved.
    func change(_ step: String? = nil, _ f: (inout Design) -> Void) {
        var d = design; f(&d); guard d != design else { return }
        if step == nil || step != last { past.append(design); if past.count > 200 { past.removeFirst() } }
        last = step; next = []; design = d; sketch = Garments.sketch(d, hangs: hangs)
    }
    func rest() { last = nil }
    private func show(_ d: Design) {
        let other = d.family != design.family; last = nil; design = d; hangs = Self.hangs(d); sketch = Garments.sketch(d, hangs: hangs)
        if let p = print, !d.prints.contains(where: { $0.id == p }) { print = nil }
        if other { part = d.family == .watch ? .metal : .body; handle = nil; draws = false; area = d.family.areas[0].id }
    }
    /// Something else altogether, with a way back.
    func start(_ d: Design) { past.append(design); next = []; show(d) }

    // MARK: Areas

    static let prints = "prints", hand = "hand"
    /// What makes a difference on a page. It only depends on the shape, so painting and pulling don't ask again.
    struct Offer { var options: [(trait: Trait, all: [Option])] = [], extras: [Extra] = [], parts: [Part] = [] }
    @ObservationIgnored private var offers: [String: Offer] = [:]
    @ObservationIgnored private var offered: Design?
    var offer: Offer {
        guard let a = now else { return Offer() }
        var bare = design; bare.paints = bare.paints.mapValues { Paint(.named("grey"), $0.fabric) }; bare.prints = []; bare.pulls = [:]
        if bare != offered { offers = [:]; offered = bare }
        if let o = offers[a.id] { return o }
        let o = Offer(options: a.traits.map { ($0, Garments.options(design, $0)) }.filter { !$0.1.isEmpty }, extras: Garments.extras(design, a), parts: Garments.parts(design, a)); offers[a.id] = o; return o
    }
    /// The pages there are something on.
    var areas: [(id: String, name: String)] {
        let seen = sketch.parts
        return design.family.areas.filter { a in a.traits.contains(where: design.offers) || !a.extras.isEmpty || a.parts.contains(where: seen.contains) }.map { ($0.id, $0.name) } + (design.family.takesPrints ? [(Self.prints, "prints")] : []) + [(Self.hand, "by hand")]
    }
    var now: Area? { design.family.areas.first { $0.id == area } }
    /// The parts of this area that can be seen, and so be painted.
    var parts: [Part] { offer.parts }
    private func settle() { rest(); draws = false; if area != Self.prints { print = nil }; if let a = now { if !a.parts.contains(part) { part = parts.first ?? .body }; let o = offer; if o.parts.isEmpty { side = .shape } else if side == .shape, o.options.isEmpty, o.extras.isEmpty { side = .color } } }
    func touch(_ p: Part) { guard let a = design.family.areas.first(where: { $0.parts.contains(p) }) else { return }; part = p; area = a.id; part = p; touches += 1 }

    // MARK: Paint

    var paint: Paint { design.paint(part) }
    /// Whether this part has its own paint, or follows the piece.
    var isOwn: Bool { part == .body || design.paints[part.rawValue] != nil }
    func paint(_ step: String? = nil, _ f: (inout Paint) -> Void) { let p = part; change(step) { d in var k = d.paint(p); f(&k); d.paints[p.rawValue] = k } }
}

/// The drawing, large. Touch a part to change it.
struct Easel: View {
    let bench: Workbench
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var glow = 0.0
    @State private var from: (Double, Double, Double, Double)?
    @State private var grabbed: (id: String, at: CGPoint)?
    @State private var stroke: [CGPoint] = []
    /// Stays the same while something is pulled, or the drawing would run away from the finger.
    @State private var held: CGRect?
    static let space = "easel"

    var body: some View {
        GeometryReader { g in
            let s = bench.sketch, f = held ?? frame(s), k = min((g.size.height - 26) / f.height, (g.size.width - 90) / f.width, 6)
            let o = CGPoint(x: g.size.width / 2 - f.midX * k, y: bench.hangs ? 13 - f.minY * k + max((g.size.height - 26 - f.height * k) / 2, 0) * 0.6 : g.size.height / 2 - f.midY * k)
            let at = CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: o.x, ty: o.y)
            ZStack(alignment: .topLeading) {
                if bench.hangs { Rod().offset(y: o.y - 14.5 * k - Rod.height / 2) }
                Canvas { c, _ in
                    let hang = bench.hangs ? Garments.hanger(for: bench.piece.type.group) : ([], [])
                    c.withCGContext { x in x.concatenate(at); Sketch(layers: hang.0 + s.layers + hang.1, box: s.box).paint(in: x) }
                }
                if glow > 0 { Path(s.outline(of: bench.part)).applying(at).stroke(Theme.accent, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round)).opacity(glow).allowsHitTesting(false) }
                if bench.area == Workbench.prints { prints(at, k) }
                if bench.area == Workbench.hand { hands(at, k) }
                if !stroke.isEmpty { Path { p in p.addLines(stroke) }.stroke(Color(bench.pen), style: StrokeStyle(lineWidth: 0.6 * k, lineCap: .round, lineJoin: .round)).allowsHitTesting(false) }
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .topLeading).contentShape(.rect).coordinateSpace(.named(Self.space))
            .gesture(drawing(at), isEnabled: bench.draws)
            .onTapGesture(coordinateSpace: .local) { p in touch(p.applying(at.inverted()), slop: 14 / k) }
            .simultaneousGesture(sizing, isEnabled: bench.print != nil && !bench.draws)
        }
        .background(.field).clipped()
        .onChange(of: bench.touches) { glow = 1; withAnimation(still ? .linear(duration: 1.2) : .easeOut(duration: 0.9).delay(0.25)) { glow = 0 } }
        .accessibilityElement(children: .ignore).accessibilityLabel(bench.piece.title).accessibilityAddTraits([.isImage, .updatesFrequently])
    }
    /// Wide enough for the hanger, and the same on both sides of it.
    private func frame(_ s: Sketch) -> CGRect {
        guard bench.hangs else { return s.box }
        let w = max(-s.box.minX, s.box.maxX, 21); return CGRect(x: -w, y: -17, width: w * 2, height: s.box.maxY + 17)
    }
    private func touch(_ p: CGPoint, slop: CGFloat) {
        if bench.area == Workbench.prints { if let hit = bench.design.prints.last(where: { abs($0.x - p.x) < max($0.size * 0.8, 5) && abs($0.y - p.y) < max($0.size * 0.7, 5) }) { bench.print = hit.id; return } }
        if bench.area == Workbench.hand { return }
        if let part = bench.sketch.part(at: p, slop: slop) { withAnimation(.snappy) { bench.touch(part) } }
    }

    // MARK: Prints

    @ViewBuilder private func prints(_ at: CGAffineTransform, _ k: CGFloat) -> some View {
        if let id = bench.print, let p = bench.design.prints.first(where: { $0.id == id }), !bench.draws {
            let b = Garments.space(of: p).insetBy(dx: -1.4, dy: -1.4).applying(at)
            RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.accent, style: StrokeStyle(lineWidth: 2, dash: [5, 4])).frame(width: b.width, height: b.height).padding(12).contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .named(Self.space)).onChanged { v in
                    let o = from ?? (p.x, p.y, p.size, p.angle); from = o; move { $0.x = o.0 + v.translation.width / k; $0.y = o.1 + v.translation.height / k }
                }.onEnded { _ in from = nil; bench.rest() })
                .position(x: b.midX, y: b.midY)
        }
    }
    private func move(_ f: (inout Print) -> Void) { bench.change("move") { d in if let i = d.prints.firstIndex(where: { $0.id == bench.print }) { f(&d.prints[i]) } } }
    private var sizing: some Gesture {
        SimultaneousGesture(MagnifyGesture(), RotateGesture()).onChanged { v in
            guard let p = bench.design.prints.first(where: { $0.id == bench.print }) else { return }
            let o = from ?? (p.x, p.y, p.size, p.angle); from = o
            move { $0.size = min(max(o.2 * Double(v.first?.magnification ?? 1), 1), 60); $0.angle = (o.3 + (v.second?.rotation.degrees ?? 0)).truncatingRemainder(dividingBy: 360) }
        }.onEnded { _ in from = nil; bench.rest() }
    }
    private func drawing(_ at: CGAffineTransform) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local).onChanged { stroke.append($0.location) }.onEnded { _ in
            let all = stroke.map { $0.applying(at.inverted()) }; stroke = []; guard !all.isEmpty else { return }
            // Kept as lines around a middle, in tenths of its size, so that it can be moved and made larger like any other print.
            bench.change { d in
                var thin: [CGPoint] = []; for p in all where thin.last.map({ hypot($0.x - p.x, $0.y - p.y) > 0.35 }) ?? true { thin.append(p) }
                let i = d.prints.firstIndex { p in if case .lines = p.what { p.id == bench.print && p.color == bench.pen } else { false } }
                if let i, case .lines(let old) = d.prints[i].what { let q = d.prints[i], a = -q.angle * .pi / 180; d.prints[i].what = .lines(old + [thin.flatMap { p in let x = p.x - q.x, y = p.y - q.y; return [round3((x * cos(a) - y * sin(a)) / q.size), round3((x * sin(a) + y * cos(a)) / q.size)] }]) }
                else { let x = (thin.map(\.x).min()! + thin.map(\.x).max()!) / 2, y = (thin.map(\.y).min()! + thin.map(\.y).max()!) / 2; var n = Print(.lines([thin.flatMap { [round3(($0.x - x) / 12), round3(($0.y - y) / 12)] }]), color: bench.pen); n.x = x; n.y = y; n.size = 12; d.prints.append(n); bench.print = n.id }
            }
        }
    }
    private func round3(_ v: CGFloat) -> Double { (v * 1000).rounded() / 1000 }

    // MARK: By hand

    private func hands(_ at: CGAffineTransform, _ k: CGFloat) -> some View {
        let d = bench.design, all = Garments.handles(d).flatMap { h in h.isPaired ? [(h, false), (h, true)] : [(h, false)] }
        return ZStack(alignment: .topLeading) {
                ForEach(Array(all.enumerated()), id: \.offset) { _, x in
                    let (h, left) = x, name = h.id + (left ? "<" : ""), by = Garments.pull(d, h, left: left), p = Garments.place(d, h, left: left).applying(at), on = grabbed?.id == name || bench.handle == name
                    Circle().fill(on ? Theme.accent : Theme.paper).strokeBorder(Theme.accent, lineWidth: 2.5).frame(width: on ? 22 : 16, height: on ? 22 : 16).frame(width: 44, height: 44).contentShape(.circle)
                        .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space)).onChanged { v in
                            if grabbed == nil { grabbed = (name, CGPoint(x: by.width, y: by.height)); held = frame(bench.sketch) }
                            guard let g = grabbed, g.id == name else { return }
                            pull(h, left: left, to: CGSize(width: g.at.x + v.translation.width / k, height: g.at.y + v.translation.height / k))
                        }.onEnded { _ in grabbed = nil; withAnimation(.snappy) { held = nil }; bench.rest() })
                        .position(p)
                }
        }
    }
    private func pull(_ h: Handle, left: Bool, to: CGSize) {
        bench.handle = h.id + (left ? "<" : "")
        bench.change("pull" + h.id) { d in
            let r = Garments.reach(d, h), v = Pull(x: h.isCentered ? 0 : min(max(to.width, r.x.lowerBound), r.x.upperBound), y: min(max(to.height, r.y.lowerBound), r.y.upperBound))
            if bench.oneSide, h.isPaired {
                // From now on each side has its own.
                if left { d.pulls[h.id + "<"] = v } else { if d.pulls[h.id + "<"] == nil { let was = Garments.pull(d, h, left: true); d.pulls[h.id + "<"] = Pull(x: was.width, y: was.height) }; d.pulls[h.id] = v }
            } else { d.pulls[h.id + "<"] = nil; d.pulls[h.id] = left ? Pull(x: -v.x, y: v.y) : v }
        }
    }
}
