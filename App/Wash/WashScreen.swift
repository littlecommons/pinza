import Model
import SwiftUI

/// What's on the line, what goes in next, and what was washed.
struct WashScreen: View {
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    /// Taken out of a load for this time.
    @State private var left: Set<UUID> = []
    var body: some View {
        let c = library.closet, line = c.washing, loads = Load.suggest(c.dirty)
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                if !line.isEmpty { hanging(line, c) }
                if loads.isEmpty {
                    EmptyState(title: line.isEmpty ? "nothing to wash" : "the basket is empty", text: "pieces come here by themselves when they've been worn as often as they can be. you can also put something in the basket earlier.").column()
                } else {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("to wash").font(.serif(.title2)).accessibilityAddTraits(.isHeader)
                        ForEach(loads) { l in LoadCard(load: l, left: $left) }
                    }
                    .column(1060)
                }
                Button("put something in the basket", systemImage: "basket") { navigator.cover = .basket }.buttonStyle(ChipButton(rest: Theme.deep)).disabled(c.present.isEmpty).column(1060)
                past(c)
            }
            .padding(.top, 8).padding(.bottom, 90)
        }
        .page(.field).navigationTitle("wash")
    }

    private func hanging(_ line: [Piece], _ c: Closet) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) { Text("in the wash").font(.serif(.title2)).accessibilityAddTraits(.isHeader); Text("touch a piece when it's back in the closet.").foregroundStyle(.fieldQuiet) }.padding(.horizontal, Theme.edge)
            ClothesLine(pieces: line) { p in library.change("“\(p.title)” is back") { $0.back([p.id]) } }
            Button(line.count == 1 ? "it's dry and back" : "all \(line.count) are back in the closet") { library.change("\(Say.count(line.count, "piece")) back in the closet") { $0.back(line.map(\.id)) } }.buttonStyle(BigButton()).frame(maxWidth: 520).padding(.horizontal, Theme.edge).frame(maxWidth: .infinity)
        }
        .padding(.bottom, 8)
    }

    @ViewBuilder private func past(_ c: Closet) -> some View {
        let all = c.washes.sorted { $0.started > $1.started }
        if !all.isEmpty {
            Block("washed") { LazyVStack(spacing: 0) { ForEach(all) { w in NavigationLink(value: Navigator.Place.wash(w.id)) { WashRow(wash: w) }.buttonStyle(.plain) } } }.column(1060)
        }
    }
}

/// Pieces that go in together. A touch leaves one out for this time.
private struct LoadCard: View {
    let load: Load
    @Binding var left: Set<UUID>
    @Environment(Library.self) private var library
    var body: some View {
        let inside = load.pieces.filter { !left.contains($0.id) }, c = library.closet
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(load.lane.name).font(.serif(.title3)).accessibilityAddTraits(.isHeader)
                if let why { Text(why).font(.subheadline).foregroundStyle(.fieldQuiet) }
            }
            ScrollView(.horizontal) {
                HStack(alignment: .bottom, spacing: 14) {
                    ForEach(load.pieces) { p in
                        let out = left.contains(p.id)
                        Button { withAnimation(.snappy) { if out { left.remove(p.id) } else { left.insert(p.id) } } } label: { FittedPiece(piece: p, limit: 2).frame(width: 74, height: 92).opacity(out ? 0.25 : 1).overlay(alignment: .bottomTrailing) { if c.state(p) == .basket, !out { DropTag(isFull: true) } }.contentShape(.rect) }
                            .buttonStyle(.plain).accessibilityLabel(p.title).accessibilityValue(out ? "left out" : Say.state(c.state(p))).accessibilityAddTraits(out ? [] : .isSelected).accessibilityHint(out ? "takes it along" : "leaves it out")
                    }
                }
            }
            .scrollIndicators(.hidden).scrollClipDisabled()
            let row = inside.isEmpty
            HStack(spacing: 8) {
                Button(load.lane == .wipe ? "clean \(count(inside.count))" : load.lane == .dryClean ? "take \(count(inside.count)) to the cleaner" : "wash \(count(inside.count))") { wash(inside, isDone: false) }.buttonStyle(BigButton()).disabled(row)
                Menu("other ways", systemImage: "ellipsis") {
                    Button("already washed and back", systemImage: "checkmark") { wash(inside, isDone: true) }
                    Button("not dirty after all", systemImage: "arrow.uturn.backward") { library.change("marked as clean") { $0.wash(inside.map(\.id), method: .aired, name: nil, isDone: true) } }
                }
                .labelStyle(.iconOnly).buttonStyle(ChipButton(rest: Theme.deep)).frame(minWidth: 52, minHeight: 56).disabled(row)
            }
        }
        .padding(.bottom, 22).overlay(alignment: .bottom) { Hair(color: Theme.fieldLine) }
    }
    private func count(_ n: Int) -> String { n == 0 ? "" : n == 1 ? "this one" : "these \(n)" }
    private var why: String? {
        switch load.lane {
        case .hand: return "their label or material asks for it"
        case .dryClean: return "their label says so"
        case .wipe: return "brush, wipe or air them"
        default:
            let warm = load.degrees.map { "up to \($0)°, as the labels say" }
            guard load.unknown > 0 else { return warm }
            return [warm, load.unknown == load.pieces.count ? "no label written down, so check how warm" : "\(Say.count(load.unknown, "label")) not written down"].compactMap { $0 }.joined(separator: " · ")
        }
    }
    private func wash(_ p: [Piece], isDone: Bool) {
        let ids = p.map(\.id), l = load
        library.change(isDone ? "\(Say.count(ids.count, "piece")) clean and in the closet" : "\(Say.count(ids.count, "piece")) in the wash") { $0.wash(ids, method: l.lane.method, degrees: l.degrees, name: l.lane.name, isDone: isDone) }
        left.subtract(ids)
    }
}

/// A line that hangs through under the weight, with real pins.
struct ClothesLine: View {
    let pieces: [Piece]
    let tap: (Piece) -> Void
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.horizontalSizeClass) private var wide
    @State private var sways = false
    @State private var room: CGFloat = 390
    var body: some View {
        let scale: CGFloat = wide == .regular ? 1.35 : 1.05, gap: CGFloat = 16
        let sizes = pieces.map { p in let b = Measure.box(p), k = p.type.group.hangs ? scale : scale * 1.5; return CGSize(width: max(b.width * k, 44), height: b.height * k) }
        let total = sizes.reduce(0) { $0 + $1.width + gap } + 40, tall = (sizes.map(\.height).max() ?? 0) + 56
        ScrollView(.horizontal) {
            let width = max(total, room), start = (width - total) / 2 + 24 - gap / 2 + 8
            ZStack(alignment: .topLeading) {
                Path { p in p.move(to: .init(x: -40, y: sag(-40, width))); for x in stride(from: -40, through: width + 200, by: 8) { p.addLine(to: .init(x: x, y: sag(x, width))) } }.stroke(Theme.accent, style: .init(lineWidth: 2, lineCap: .round)).accessibilityHidden(true)
                ForEach(Array(pieces.enumerated()), id: \.element.id) { i, p in
                    let x = start + sizes[..<i].reduce(0) { $0 + $1.width + gap }, s = sizes[i], y = sag(x + s.width / 2, width)
                    Button { tap(p) } label: {
                        PieceView(piece: p, scale: p.type.group.hangs ? scale : scale * 1.5).frame(width: s.width, height: s.height)
                            .overlay(alignment: .top) { let half = min(s.width * 0.24, 20); ZStack { Clothespin(height: 22).offset(x: -half); Clothespin(height: 22).offset(x: half) }.offset(y: -11) }.contentShape(.rect)
                    }
                    .buttonStyle(.plain).rotationEffect(.degrees(sways ? 0.9 : -0.9), anchor: .top).animation(still ? nil : .easeInOut(duration: 2.2).repeatForever(autoreverses: true).delay(Double(i % 5) * 0.23), value: sways)
                    .offset(x: x, y: y).accessibilityLabel(p.title).accessibilityHint("puts it back in the closet").transition(.scale(scale: 0.6, anchor: .top).combined(with: .opacity))
                }
            }
            .frame(width: width, height: tall, alignment: .topLeading)
        }
        .scrollIndicators(.hidden).onGeometryChange(for: CGFloat.self) { $0.size.width } action: { room = $0 }.onAppear { if !still { sways = true } }
    }
    private func sag(_ x: CGFloat, _ w: CGFloat) -> CGFloat { let t = x / w; return 12 + 4 * 24 * t * (1 - t) }
}

struct WashRow: View {
    let wash: Wash
    @Environment(Library.self) private var library
    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(wash.method == .aired ? "aired" : wash.name ?? wash.method.name).font(.headline)
                Text([Say.day(Day(wash.started)), wash.degrees.map { "\($0)°" }, Say.count(wash.entries.count, "piece")].compactMap { $0 }.joined(separator: " · ")).font(.subheadline).foregroundStyle(.fieldQuiet)
            }
            Spacer(minLength: 0)
            HStack(spacing: -10) { ForEach(library.closet.pieces(wash.pieces).prefix(4)) { FittedPiece(piece: $0).frame(width: 34, height: 40) } }
            Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(.fieldQuiet).accessibilityHidden(true)
        }
        .frame(minHeight: 66).contentShape(.rect).overlay(alignment: .bottom) { Hair(color: Theme.fieldLine) }.accessibilityElement(children: .combine)
    }
}

/// One wash, to look at or to put right.
struct WashPage: View {
    let id: UUID
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let c = library.closet
        if let w = c.washes.first(where: { $0.id == id }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ChipChoice(name: "how", selection: Binding(get: { w.method }, set: { m in edit { $0.method = m ?? .machine; if m != .machine { $0.degrees = nil }; if $0.name != nil, Load.Lane(rawValue: $0.name!) == nil || m != .machine { $0.name = nil } } }), options: Wash.Method.allCases.map { ($0, $0.name) }, isOptional: false).column()
                    if w.method == .machine { ChipChoice(name: "how warm", selection: Binding(get: { w.degrees }, set: { d in edit { $0.degrees = d } }), options: [20, 30, 40, 60, 90].map { ($0, "\($0)°") }).column() }
                    DatePicker("when", selection: Binding(get: { w.started }, set: { d in edit { $0.started = d; for i in $0.entries.indices { if let b = $0.entries[i].back { $0.entries[i].back = max(b, d) } } } }), in: ...Date.now).foregroundStyle(.quiet).tint(.walnut).column()
                    Rails(pieces: c.pieces(w.pieces), action: .init(tap: { navigator.open(.piece($0.id)) }, hint: "opens it")).padding(.vertical, 20).background(.field)
                    Button("forget this wash", systemImage: "trash") { library.change("the wash was forgotten") { _ in .init(removed: [w]) }; dismiss() }.buttonStyle(ChipButton()).column()
                }
                .padding(.vertical, 10).padding(.bottom, 80)
            }
            .page().navigationTitle(w.method == .aired ? "aired" : w.name ?? w.method.name)
        }
    }
    private func edit(_ change: @escaping (inout Wash) -> Void) { library.change { c in guard var w = c.washes.first(where: { $0.id == id }) else { return .init() }; change(&w); return .init(changed: [w]) } }
}
