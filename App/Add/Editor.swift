import Drawings
import Model
import Rows
import SwiftUI

/// The clothing editor: the drawing, and everything about the part in hand.
struct Editor: View {
    @Bindable var bench: Workbench
    /// Offers to make something else of it. While adding, going back does that.
    var changesKind = false
    @Environment(\.verticalSizeClass) private var tall
    @Environment(\.dynamicTypeSize) private var type
    @State private var room = CGSize(width: 390, height: 700)
    @State private var picksKind = false
    /// While somebody goes through the choices the drawing makes room for them.
    @State private var isReading = false
    /// Whether there is more below than fits.
    @State private var goesOn = false
    /// On a small phone it's lower, so that the second row of choices looks in and people see that there is more.
    private var drawing: CGFloat { min(max(room.height * (type.isAccessibilitySize ? 0.34 : room.height < 560 ? 0.35 : 0.45), 165), 420) }
    private struct Scrolled: Equatable { var y: CGFloat, all: CGFloat, seen: CGFloat }

    var body: some View {
        let beside = tall == .compact || room.width > 600
        let layout = beside ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
        layout {
            Easel(bench: bench).frame(height: beside ? nil : isReading ? drawing * 0.62 : drawing).frame(maxHeight: beside ? .infinity : nil)
                .overlay(alignment: .bottomLeading) { stepButton("undo", "arrow.uturn.backward", bench.canUndo) { bench.undo() } }
                .overlay(alignment: .bottomTrailing) { stepButton("redo", "arrow.uturn.forward", bench.canRedo) { bench.redo() } }
            VStack(spacing: 0) {
                areas
                ScrollView { content.padding(.horizontal, Theme.edge).padding(.top, 14).padding(.bottom, 24).frame(maxWidth: .infinity, alignment: .leading) }.id(bench.area).scrollDismissesKeyboard(.interactively).scrollEdgeEffectHidden(true, for: .top).environment(\.isRoomy, beside && room.height > 760)
                    .scrollIndicatorsFlash(onAppear: true).scrollIndicatorsFlash(trigger: bench.area)
                    .onScrollGeometryChange(for: Scrolled.self) { Scrolled(y: ($0.contentOffset.y + $0.contentInsets.top).rounded(), all: $0.contentSize.height.rounded(), seen: $0.containerSize.height.rounded()) } action: { _, s in
                        let more = s.all - s.seen - s.y > 24; if more != goesOn { goesOn = more }
                        // It comes back at the very top. When little is hidden it stays as it is, or it would go back and forth.
                        if beside { return }; if !isReading, s.y > 20, s.all - s.seen > drawing * 0.38 + 50 { withAnimation(.snappy) { isReading = true } } else if isReading, s.y <= 0 { withAnimation(.snappy) { isReading = false } }
                    }
                    // Above the button. Without one the choices run on to the edge of the screen.
                    .overlay(alignment: .bottom) { if goesOn, !changesKind, tall != .compact { Hair() } }
            }
            .frame(maxWidth: beside ? min(room.width * 0.55, 460) : .infinity)
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { room = $0 }
        .onChange(of: bench.area) { isReading = false }
        .page().sensoryFeedback(.selection, trigger: bench.touches)
        .toolbar { if changesKind { ToolbarItem(placement: .topBarTrailing) { Button("something else") { picksKind = true } } } }
        .sheet(isPresented: $picksKind) { NavigationStack { Starts { d in bench.start(d); picksKind = false }.navigationTitle("what is it?").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button("cancel", systemImage: "xmark") { picksKind = false } } } }.tint(.ink) }
    }
    private func stepButton(_ name: String, _ icon: String, _ on: Bool, _ act: @escaping () -> Void) -> some View {
        Button(name, systemImage: icon) { withAnimation(.snappy) { act() } }.labelStyle(.iconOnly).font(.body.weight(.semibold)).foregroundStyle(.fieldQuiet).frame(width: 48, height: 48).contentShape(.rect).buttonStyle(.plain).dynamicTypeSize(...DynamicTypeSize.accessibility1).opacity(on ? 1 : 0.3).disabled(!on)
    }

    private var areas: some View {
        ScrollViewReader { r in
            ScrollView(.horizontal) {
                HStack(spacing: 8) { ForEach(bench.areas, id: \.id) { a in let on = bench.area == a.id
                    Button(a.name) { withAnimation(.snappy) { bench.area = a.id; if bench.now != nil { bench.touches += 1 } } }.buttonStyle(ChipButton(isOn: on)).accessibilityAddTraits(on ? .isSelected : []).id(a.id) } }.padding(.horizontal, Theme.edge).padding(.vertical, 10)
            }
            .scrollIndicators(.hidden).scrollEdgeEffectHidden(true, for: .top).onChange(of: bench.area, initial: true) { withAnimation { r.scrollTo(bench.area, anchor: .center) } }
        }
        .overlay(alignment: .bottom) { Hair() }
    }

    @ViewBuilder private var content: some View {
        if bench.area == Workbench.prints { PrintTools(bench: bench) }
        else if bench.area == Workbench.hand { HandTools(bench: bench) }
        else if bench.now != nil {
            let offer = bench.offer, canPaint = !offer.parts.isEmpty, hasShape = !offer.options.isEmpty || !offer.extras.isEmpty
            VStack(alignment: .leading, spacing: 18) {
                if canPaint { Picker("what to change", selection: $bench.side) { ForEach(Workbench.Side.allCases.filter { $0 != .shape || hasShape }, id: \.self) { Text($0.rawValue).tag($0) } }.pickerStyle(.segmented) }
                if hasShape && bench.side == .shape || !canPaint { ShapeTools(bench: bench) } else { PaintTools(bench: bench) }
            }
        }
    }
}

/// Whether there is space to show every choice at once, as on an iPad.
extension EnvironmentValues { @Entry fileprivate var isRoomy = false }

/// A row of small drawings that goes past the edges.
private struct Row<Content: View>: View {
    let name: String
    /// What is chosen, so that it's in sight.
    var chosen: String?
    @ViewBuilder let content: Content
    @Environment(\.isRoomy) private var isRoomy
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(name).font(.subheadline).foregroundStyle(.quiet).accessibilityHidden(true)
            if isRoomy { LazyVGrid(columns: [GridItem(.adaptive(minimum: 76, maximum: 150), spacing: 8)], alignment: .leading, spacing: 8) { content } }
            else { ScrollViewReader { r in
                ScrollView(.horizontal) { LazyHStack(spacing: 8) { content }.padding(.horizontal, Theme.edge) }.scrollIndicators(.hidden).padding(.horizontal, -Theme.edge).fixedSize(horizontal: false, vertical: true)
                    .onAppear { if let chosen { r.scrollTo(chosen, anchor: .center) } }
            } }
        }
        .accessibilityElement(children: .contain).accessibilityLabel(name)
    }
}

/// The piece as it would be with one thing changed.
private struct Tile: View {
    let design: Design, name: String, isOn: Bool
    /// The space to look at, in centimeters, when the whole would be too small.
    var focus: CGRect?
    let act: () -> Void
    @ScaledMetric(relativeTo: .caption) private var side = 76.0
    @Environment(\.displayScale) private var pixels
    var body: some View {
        Button(action: act) {
            VStack(spacing: 6) {
                picture.frame(width: 60, height: 60)
                Text(name).font(.caption).lineLimit(2, reservesSpace: true).multilineTextAlignment(.center).minimumScaleFactor(0.8)
            }
            .padding(8).frame(width: min(side, 150)).frame(minHeight: 104).background(.field, in: .rect(cornerRadius: 16)).overlay { if isOn { RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.accent, lineWidth: 2.5) } }.contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityLabel(name).accessibilityAddTraits(isOn ? .isSelected : [])
    }
    @ViewBuilder private var picture: some View {
        let p = Piece(design, created: .distantPast)
        if let focus {
            let b = Measure.box(p), k = 60 / max(focus.width, focus.height), s = Painter.sketch(Look(p)).box
            PieceView(piece: p, scale: k).offset(x: (s.midX - focus.midX) * k, y: (s.midY - focus.midY) * k).frame(width: 60, height: 60).clipped().accessibilityHidden(true); let _ = b
        } else { FittedPiece(piece: p) }
    }
}

private struct ShapeTools: View {
    let bench: Workbench
    var body: some View {
        let d = bench.design, offer = bench.offer
        VStack(alignment: .leading, spacing: 20) {
            ForEach(offer.options, id: \.trait) { t, all in
                let focus = focus(t, all)
                Row(name: t.name, chosen: d[t]) { ForEach(all) { o in
                    Tile(design: with { $0[t] = o.id }, name: o.name, isOn: d[t] == o.id, focus: focus) { withAnimation(.snappy) { bench.change { $0[t] = o.id } } }
                } }
            }
            if !offer.extras.isEmpty {
                Row(name: offer.options.isEmpty ? "add or take away" : "also") { ForEach(offer.extras, id: \.self) { e in let on = d.has(e)
                    Tile(design: with { $0.set(e, true) }, name: e.name, isOn: on) { withAnimation(.snappy) { bench.change { $0.set(e, !on) } } }
                } }
            }
        }
    }
    private func with(_ f: (inout Design) -> Void) -> Design { var d = bench.design; f(&d); return d }
    /// What the tiles of a trait look at. Where size is what differs they share one scale, or a boxy t-shirt would look like a slim one.
    private func focus(_ t: Trait, _ all: [Option]) -> CGRect? {
        let family = bench.design.family; guard family.hasShoulders || family == .trousers || family == .skirt else { return nil }
        if [.fit, .length, .leg, .skirt, .shoulders, .sleeve, .arm, .top].contains(t) {
            let b = all.map { o in Garments.sketch(with { $0[t] = o.id }, hangs: false).box }.reduce(CGRect.null) { $0.union($1) }, side = max(b.width, b.height)
            return CGRect(x: b.midX - side / 2, y: b.midY - side / 2, width: side, height: side)
        }
        guard family.hasShoulders else { return nil }
        return switch t { case .neck, .collar: CGRect(x: -17, y: -11, width: 34, height: 34); case .hood: CGRect(x: -20, y: -14, width: 40, height: 40); default: nil }
    }
}

private struct PaintTools: View {
    let bench: Workbench
    /// Which color of the pattern is being chosen.
    @State private var number = 0
    @State private var samples = false
    var body: some View {
        let parts = bench.parts, k = bench.paint
        VStack(alignment: .leading, spacing: 18) {
            if parts.count > 1 || bench.part != .body {
                FlowRow {
                    if parts.count > 1 { ForEach(parts, id: \.self) { p in let on = p == bench.part; Button(p.name) { withAnimation(.snappy) { bench.part = p; bench.touches += 1; bench.rest() } }.buttonStyle(ChipButton(isOn: on)).accessibilityAddTraits(on ? .isSelected : []) } }
                    if bench.isOwn, bench.part != .body { Button("like the rest", systemImage: "arrow.uturn.backward") { let p = bench.part; withAnimation(.snappy) { bench.change { $0.paints[p.rawValue] = nil } } }.buttonStyle(ChipButton()) }
                }
            }
            switch bench.side {
            case .fabric:
                Row(name: "fabric", chosen: k.fabric.rawValue) { ForEach(Fabric.allCases, id: \.self) { f in SwatchTile(paint: Paint(k.color, f), name: f.name, isOn: k.fabric == f) { bench.paint { $0.fabric = f } }.id(f.rawValue) } }
                Palette(tint: k.color, step: "color") { t in bench.paint("color") { $0.color = t } } sample: { samples = true }
            case .pattern:
                Row(name: "pattern", chosen: k.weave.rawValue) { ForEach(Weave.allCases, id: \.self) { w in SwatchTile(paint: with(k) { $0.weave = w }, name: w.name, isOn: k.weave == w) { bench.paint { $0.weave = w; if w == .plain { $0.more = []; $0.size = 1; $0.angle = 0 }; if $0.more.count > w.colors { $0.more = Array($0.more.prefix(w.colors)) } } }.id(w.rawValue) } }
                if k.weave != .plain {
                    Measured(name: "size", value: k.size, range: 0.4...3, step: 0.1, say: "\(Int((k.size * 100).rounded())) percent") { v in bench.paint("size") { $0.size = v } }
                    Measured(name: "direction", value: k.angle, range: 0...180, step: 5, say: "\(Int(k.angle)) degrees") { v in bench.paint("angle") { $0.angle = v } }
                    let n = min(number, k.weave.colors - 1)
                    if k.weave.colors > 1 { Picker("which color", selection: $number) { ForEach(0..<k.weave.colors, id: \.self) { Text($0 == 0 ? "first color" : "second color").tag($0) } }.pickerStyle(.segmented) }
                    Palette(tint: k.second(n), step: "second") { t in bench.paint("second\(n)") { p in while p.more.count <= n { p.more.append(p.second(p.more.count)) }; p.more[n] = t } } sample: { samples = true }
                }
            default: Palette(tint: k.color, step: "color") { t in bench.paint("color") { $0.color = t } } sample: { samples = true }
            }
        }
        .sheet(isPresented: $samples) { ColorFromPhoto { t in if bench.side == .pattern { let n = min(number, max(bench.paint.weave.colors - 1, 0)); bench.paint { p in while p.more.count <= n { p.more.append(p.second(p.more.count)) }; p.more[n] = t } } else { bench.paint { $0.color = t } } } }
    }
    private func with(_ k: Paint, _ f: (inout Paint) -> Void) -> Paint { var k = k; f(&k); return k }
}

/// The colors of the house, any other one, and one from a photo.
struct Palette: View {
    let tint: Tint, step: String
    let choose: (Tint) -> Void
    var sample: (() -> Void)?
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Text(tint.name).font(.subheadline).foregroundStyle(.quiet).contentTransition(.opacity).accessibilityHidden(true); Spacer(minLength: 8)
                if let sample { Button("a color from a photo", systemImage: "eyedropper", action: sample).labelStyle(.iconOnly).font(.body.weight(.medium)).frame(width: 44, height: 44).contentShape(.rect).buttonStyle(.plain) }
                ColorPicker("any other color", selection: Binding(get: { Color(tint) }, set: { choose(Tint($0)) }), supportsOpacity: false).labelsHidden().frame(width: 44, height: 44)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 38, maximum: 48), spacing: 2)], spacing: 0) {
                ForEach(Tint.palette) { s in let on = tint == s.tint; Button { withAnimation(.snappy) { choose(s.tint) } } label: { ColorDot(tint: s.tint, isOn: on, size: 28).frame(width: 38) }.buttonStyle(.plain).accessibilityLabel(s.name).accessibilityAddTraits(on ? .isSelected : []) }
            }
        }
    }
}

/// A piece of cloth.
private struct SwatchTile: View {
    let paint: Paint, name: String, isOn: Bool
    let act: () -> Void
    @ScaledMetric(relativeTo: .caption) private var side = 76.0
    @Environment(\.displayScale) private var pixels
    var body: some View {
        Button { withAnimation(.snappy) { act() } } label: {
            VStack(spacing: 6) {
                Image(uiImage: Painter.cloth(paint, side: 60, pixels: pixels)).resizable().frame(width: 60, height: 60).clipShape(.rect(cornerRadius: 10))
                Text(name).font(.caption).lineLimit(2, reservesSpace: true).multilineTextAlignment(.center).minimumScaleFactor(0.8)
            }
            .padding(8).frame(width: min(side, 150)).frame(minHeight: 104).background(.field, in: .rect(cornerRadius: 16)).overlay { if isOn { RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.accent, lineWidth: 2.5) } }.contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityLabel(name).accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

private struct Measured: View {
    let name: String, value: Double, range: ClosedRange<Double>, step: Double, say: String
    let set: (Double) -> Void
    var body: some View {
        HStack(spacing: 14) { Text(name).foregroundStyle(.quiet).frame(minWidth: 74, alignment: .leading).accessibilityHidden(true); Slider(value: Binding(get: { min(max(value, range.lowerBound), range.upperBound) }, set: { set($0) }), in: range, step: step).tint(.walnut).accessibilityLabel(name).accessibilityValue(say) }.frame(minHeight: 44)
    }
}

/// Words, shapes and what somebody draws, anywhere on the piece.
private struct PrintTools: View {
    @Bindable var bench: Workbench
    @State private var samples = false
    @State private var text = ""
    @State private var isNew = false
    @FocusState private var types: Bool
    private var chosen: Print? { bench.design.prints.first { $0.id == bench.print } }
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            FlowRow {
                Button("words or a number", systemImage: "textformat") { add(.text("abc", .sport)); text = ""; isNew = true; types = true }.buttonStyle(ChipButton())
                Button(bench.draws ? "done drawing" : "draw with a finger", systemImage: "scribble") { withAnimation(.snappy) {
                    bench.draws.toggle(); guard bench.draws else { return }
                    if let c = chosen, case .lines = c.what { bench.pen = c.color } else { bench.print = nil; let k = bench.design.paint.color; if abs(k.lightness - bench.pen.lightness) < 15 { bench.pen = k.lightness > 55 ? .named("red") : .named("cream") } }
                } }.buttonStyle(ChipButton(isOn: bench.draws))
                if chosen != nil { Button("take it away", systemImage: "trash") { let id = bench.print; withAnimation(.snappy) { bench.change { $0.prints.removeAll { $0.id == id } }; bench.print = nil } }.buttonStyle(ChipButton()) }
            }
            if bench.draws { Text("draw on the piece above.").foregroundStyle(.quiet); Palette(tint: bench.pen, step: "pen") { bench.pen = $0 } }
            else if let p = chosen {
                if case .text(_, let l) = p.what {
                    HStack(spacing: 4) {
                        // Until something is written the shirt shows "abc", and nothing written means no print.
                        TextField("abc", text: $text, axis: .vertical).lineLimit(1...4).focused($types).autocorrectionDisabled().accessibilityLabel("words").padding(14).onChange(of: text) { if types, !text.isEmpty { set("words") { $0.what = .text(String(text.prefix(60)), l) } } }
                        if types { Button("done") { types = false }.fontWeight(.semibold).frame(minWidth: 60, minHeight: 44).contentShape(.rect).buttonStyle(.plain) }
                    }
                    .background(.block, in: .rect(cornerRadius: 16))
                    FlowRow { ForEach(Print.Letters.allCases, id: \.self) { x in Button(x.rawValue) { set { if case .text(let t, _) = $0.what { $0.what = .text(t, x) } } }.buttonStyle(ChipButton(isOn: x == l)).accessibilityAddTraits(x == l ? .isSelected : []) } }
                }
                Text("move it with a finger, and size or turn it with two.").font(.subheadline).foregroundStyle(.quiet)
                HStack(spacing: 8) { ForEach([("up", 0, -1), ("down", 0, 1), ("left", -1, 0), ("right", 1, 0)], id: \.0) { n, x, y in Button("move it \(n)", systemImage: "arrow.\(n)") { set("nudge") { $0.x += Double(x); $0.y += Double(y) } }.labelStyle(.iconOnly).buttonStyle(ChipButton()).buttonRepeatBehavior(.enabled) } }
                Measured(name: "size", value: p.size, range: 1...50, step: 0.5, say: "\(Int(p.size)) centimeters") { v in set("size") { $0.size = v } }
                Measured(name: "turned", value: p.angle, range: -180...180, step: 5, say: "\(Int(p.angle)) degrees") { v in set("turn") { $0.angle = v } }
                Palette(tint: p.color, step: "print") { t in set("tint") { $0.color = t } } sample: { samples = true }
            }
            if !bench.draws { Row(name: "shapes") { ForEach(Motif.allCases, id: \.self) { m in Tile(design: sample(m), name: m.rawValue, isOn: { if case .shape(m)? = chosen?.what { true } else { false } }()) { if case .shape? = chosen?.what { set { $0.what = .shape(m) } } else { add(.shape(m)) } } } } }
        }
        .onChange(of: types) { withAnimation(.snappy) { bench.types = types; if !types, text.isEmpty, case .text? = chosen?.what { let id = bench.print; bench.change("words") { $0.prints.removeAll { $0.id == id } }; bench.print = nil } } }.onDisappear { bench.types = false }
        .onAppear { if bench.print == nil { bench.print = bench.design.prints.last?.id }; read() }.onChange(of: bench.print) { read() }
        .sheet(isPresented: $samples) { ColorFromPhoto { t in set { $0.color = t } } }
    }
    private func read() { if isNew { isNew = false } else if case .text(let t, _)? = chosen?.what { text = t } }
    private func fresh(_ w: Print.What, _ d: Design) -> Print { let s = Garments.printSpot(d), l = d.paint.color.lightness; return Print(w, color: l > 60 ? .named({ if case .text = w { "black" } else { "red" } }()) : .named("cream"), x: s.x, y: s.y, size: s.size) }
    private func sample(_ m: Motif) -> Design { var d = bench.design; d.prints = [fresh(.shape(m), d)]; return d }
    private func add(_ w: Print.What) { let p = fresh(w, bench.design); withAnimation(.snappy) { bench.draws = false; bench.change { $0.prints.append(p) }; bench.print = p.id } }
    private func set(_ step: String? = nil, _ f: (inout Print) -> Void) { bench.change(step) { d in if let i = d.prints.firstIndex(where: { $0.id == bench.print }) { f(&d.prints[i]) } } }
}

/// Pulling the drawing into shape. The arrows do the same as the finger.
private struct HandTools: View {
    @Bindable var bench: Workbench
    var body: some View {
        let all = Garments.handles(bench.design), h = all.first { $0.id == bench.handle?.replacingOccurrences(of: "<", with: "") } ?? all[0], left = bench.handle?.hasSuffix("<") ?? false
        VStack(alignment: .leading, spacing: 18) {
            Text("pull the points on the drawing to change its shape.").foregroundStyle(.quiet)
            FlowRow { ForEach(all) { x in let on = x.id == h.id; Button(x.name) { bench.handle = x.id }.buttonStyle(ChipButton(isOn: on)).accessibilityAddTraits(on ? .isSelected : []) } }
            HStack(spacing: 8) {
                // What has two sides goes in and out, a single point left and right.
                let ways = [("up", "arrow.up", 0, -1), ("down", "arrow.down", 0, 1)] + (h.isPaired ? [("in", "arrow.right.and.line.vertical.and.arrow.left", -1, 0), ("out", "arrow.left.and.line.vertical.and.arrow.right", 1, 0)] : [("left", "arrow.left", -1, 0), ("right", "arrow.right", 1, 0)])
                ForEach(ways, id: \.0) { n, icon, x, y in
                    if !(h.isCentered && x != 0) { Button("\(h.name) \(n)", systemImage: icon) { nudge(h, left, Double(x), Double(y)) }.labelStyle(.iconOnly).buttonStyle(ChipButton()).buttonRepeatBehavior(.enabled) }
                }
            }
            if all.contains(where: \.isPaired) { Toggle("only one side", isOn: $bench.oneSide).tint(.walnut).frame(minHeight: 44) }
            if !bench.design.pulls.isEmpty { Button("back to how it was", systemImage: "arrow.uturn.backward") { withAnimation(.snappy) { bench.change { $0.pulls = [:] } } }.buttonStyle(ChipButton()) }
        }
    }
    private func nudge(_ h: Handle, _ left: Bool, _ x: Double, _ y: Double) {
        let one = bench.oneSide && h.isPaired, key = h.id + (one && left ? "<" : "")
        bench.change("nudge" + key) { d in
            let was = Garments.pull(d, h, left: one && left), out: Double = one && left ? -1 : 1, r = Garments.reach(d, h)
            if one, !left, d.pulls[h.id + "<"] == nil { d.pulls[h.id + "<"] = Pull(x: -was.width, y: was.height) }
            d.pulls[key] = Pull(x: min(max(was.width + x * out, r.x.lowerBound), r.x.upperBound), y: min(max(was.height + y, r.y.lowerBound), r.y.upperBound))
        }
    }
}
