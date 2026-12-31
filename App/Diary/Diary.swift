import Model
import Rows
import SwiftUI

/// Months of what was worn, and what the numbers say.
struct DiaryScreen: View {
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @State private var month: Day?
    var body: some View {
        let shown = month ?? Day(year: navigator.today.year, month: navigator.today.month, day: 1)
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                VStack(spacing: 10) {
                    HStack {
                        Text(shown.date.formatted(shown.year == navigator.today.year ? .dateTime.month(.wide) : .dateTime.month(.wide).year()).lowercased()).font(.serif(.title2)).accessibilityAddTraits(.isHeader)
                        Spacer()
                        Button("the month before", systemImage: "chevron.backward") { move(shown, -1) }; Button("the month after", systemImage: "chevron.forward") { move(shown, 1) }.disabled(shown.year == navigator.today.year && shown.month == navigator.today.month)
                    }
                    .labelStyle(.iconOnly).buttonStyle(ChipButton())
                    MonthView(first: shown)
                }
                .column(1060).gesture(DragGesture(minimumDistance: 40).onEnded { g in if abs(g.translation.width) > abs(g.translation.height) * 1.5 { move(shown, g.translation.width < 0 ? 1 : -1) } })
                Numbers()
            }
            .padding(.top, 8).padding(.bottom, 90)
        }
        .page().navigationTitle("diary")
    }
    private func move(_ m: Day, _ by: Int) {
        let n = m.year * 12 + m.month - 1 + by, to = Day(year: n / 12, month: n % 12 + 1, day: 1)
        if to <= navigator.today { withAnimation(.snappy) { month = to } }
    }
}

private struct MonthView: View {
    let first: Day
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @Environment(\.horizontalSizeClass) private var wide
    var body: some View {
        let start = Calendar.current.firstWeekday, lead = (Calendar.current.component(.weekday, from: first.date) - start + 7) % 7
        let next = first.month == 12 ? Day(year: first.year + 1, month: 1, day: 1) : Day(year: first.year, month: first.month + 1, day: 1), count = first.days(until: next)
        let tall: CGFloat = wide == .regular ? 118 : 74
        VStack(spacing: 4) {
            HStack(spacing: 4) { ForEach(0..<7, id: \.self) { n in Text(Calendar.current.veryShortStandaloneWeekdaySymbols[(n + start - 1) % 7].lowercased()).font(.caption).foregroundStyle(.quiet).frame(maxWidth: .infinity) } }.dynamicTypeSize(...DynamicTypeSize.xxLarge).accessibilityHidden(true)
            ForEach(0..<((lead + count + 6) / 7), id: \.self) { w in
                HStack(spacing: 4) {
                    ForEach(0..<7, id: \.self) { d in
                        let n = w * 7 + d - lead
                        if n >= 0, n < count { cell(first.adding(days: n), tall) } else { Color.clear.frame(maxWidth: .infinity).frame(height: tall) }
                    }
                }
            }
        }
    }
    private func cell(_ d: Day, _ tall: CGFloat) -> some View {
        let c = library.closet, log = c.log(d), pieces = c.pieces(log?.pieces ?? []), isToday = d == navigator.today, future = d > navigator.today
        return Button { navigator.open(.day(d)) } label: {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 10).fill(pieces.isEmpty ? Theme.block.opacity(future ? 0.25 : 0.7) : Theme.field)
                if !pieces.isEmpty { OutfitView(pieces: { let seen = pieces.filter { $0.type.group != .underneath }; return seen.isEmpty ? pieces : seen }()).padding(.horizontal, 3).padding(.top, 15).padding(.bottom, 4) }
                Text("\(d.day)").font(.system(size: 11, weight: isToday ? .bold : .medium, design: .serif)).foregroundStyle(isToday ? Theme.onAccent : pieces.isEmpty ? Theme.quiet : Theme.ink).padding(.horizontal, 5).padding(.vertical, 1).background(isToday ? Theme.accent : .clear, in: .capsule).padding(2)
                if !(log?.note ?? "").isEmpty { Circle().fill(.walnut).frame(width: 5, height: 5).frame(maxWidth: .infinity, alignment: .trailing).padding(6) }
            }
            .frame(maxWidth: .infinity).frame(height: tall).contentShape(.rect)
        }
        .buttonStyle(.plain).disabled(future).accessibilityLabel(Say.day(d, from: navigator.today)).accessibilityValue(pieces.isEmpty ? "nothing written down" : pieces.map(\.title).joined(separator: ", "))
    }
}

/// Plain counts, each with what it stands on.
private struct Numbers: View {
    enum Span: String, CaseIterable { case month = "30 days", season = "3 months", year = "a year", all = "always"
        var days: Int? { switch self { case .month: 29; case .season: 89; case .year: 364; case .all: nil } } }
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @State private var span = Span.season
    var body: some View {
        let c = library.closet, n = c.numbers(since: span.days.map { navigator.today.adding(days: -$0) }, on: navigator.today)
        VStack(alignment: .leading, spacing: 30) {
            Block("looking back") {
                Picker("how far", selection: $span) { ForEach(Span.allCases, id: \.self) { Text($0.rawValue).tag($0) } }.pickerStyle(.segmented)
                if n.days == 0 { Text("nothing was written down in this time.").foregroundStyle(.quiet) } else {
                    Text("you wore \(n.worn) of your \(n.pieces) pieces, on \(Say.count(n.days, "day")) that you wrote down\(n.washes > 0 ? ", and washed \(n.washes == 1 ? "once" : "\(n.washes) times")" : "").").font(.serif(.title3)).fixedSize(horizontal: false, vertical: true)
                }
            }
            if !n.most.isEmpty { Block("worn most") { bars(n.most.prefix(5).compactMap { m in c.piece(m.piece).map { ($0, Double(m.times), Say.count(m.times, "time")) } }) } }
            if !n.cheapest.isEmpty { Block("price for each wear, lowest first") { bars(n.cheapest.prefix(5).compactMap { m in c.piece(m.piece).map { ($0, nil, Say.money(m.cost, library.currency)) } }); Text("price divided by times worn, for the pieces that have a price.").font(.footnote).foregroundStyle(.quiet) } }
            NavigationLink(value: Navigator.Place.resting) { LinkLabel(name: "not worn for long", value: "\(n.resting.count)") }.buttonStyle(.plain)
            if !n.families.isEmpty { Block("your colors") { ColorBand(families: n.families) } }
            if let s = n.spent { Text("the \(Say.count(n.priced, "piece")) with a price cost \(Say.money(s, library.currency)) together.").foregroundStyle(.quiet) }
        }
        .column(1060)
    }
    private func bars(_ rows: [(Piece, Double?, String)]) -> some View {
        let top = rows.compactMap(\.1).max() ?? 1
        return VStack(spacing: 0) { ForEach(rows, id: \.0.id) { p, v, words in
            Button { navigator.open(.piece(p.id)) } label: {
                HStack(spacing: 14) {
                    FittedPiece(piece: p).padding(5).frame(width: 52, height: 52).background(.field, in: .rect(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 6) { HStack { Text(p.title).lineLimit(1); Spacer(minLength: 8); Text(words).foregroundStyle(.quiet).monospacedDigit() }; if let v { GeometryReader { g in Capsule().fill(.walnut).frame(width: max(g.size.width * v / top, 4)) }.frame(height: 5) } }
                }
                .frame(minHeight: 64).contentShape(.rect)
            }
            .buttonStyle(.plain).accessibilityElement(children: .combine)
        } }
    }
}

/// The closet as a strip of its colors, each as wide as it has pieces.
private struct ColorBand: View {
    let families: [(Tint.Family, Int)]
    var body: some View {
        let total = families.reduce(0) { $0 + $1.1 }
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { g in HStack(spacing: 2) { ForEach(families, id: \.0) { f in Rectangle().fill(Color(f.0.sample)).frame(width: max((g.size.width - CGFloat(families.count - 1) * 2) * CGFloat(f.1) / CGFloat(max(total, 1)), 1)) } } }.frame(height: 34).clipShape(.rect(cornerRadius: 10)).overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.line, lineWidth: 1) }.accessibilityHidden(true)
            FlowRow(spacing: 12) { ForEach(families, id: \.0) { f in Text("\(f.0.name) \(f.1)").font(.subheadline).foregroundStyle(.quiet) } }
        }
    }
}
