import Model
import Rows
import SwiftUI

/// One piece: how it is, what it's been through, and what to do with it.
struct PiecePage: View {
    let id: UUID
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var wide
    @State private var isDeleting = false
    @State private var pickedDay = Date.now
    @State private var picksDay = false

    var body: some View {
        let c = library.closet
        if let p = c.piece(id) {
            ScrollView {
                let layout = wide == .regular ? AnyLayout(HStackLayout(alignment: .top, spacing: 30)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 24))
                layout { picture(p, c); VStack(alignment: .leading, spacing: 30) { words(p, c); if p.gone == nil { actions(p, c) } else { gone(p) }; numbers(p, c); facts(p); history(p, c); together(p, c) } }
                    .column(wide == .regular ? 1040 : 680).padding(.bottom, 90)
            }
            .page().navigationTitle("").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button(p.isFavorite ? "not a favorite" : "favorite", systemImage: p.isFavorite ? "heart.fill" : "heart") { edit(p) { $0.isFavorite.toggle() } } }
                ToolbarItem(placement: .topBarTrailing) { Button("change") { navigator.cover = .edit(p) } }
                ToolbarItem(placement: .topBarTrailing) { menu(p, c) }
            }
            .confirmationDialog("delete “\(p.title)” and everything written about it?", isPresented: $isDeleting, titleVisibility: .visible) {
                Button("delete it", role: .destructive) { library.change("“\(p.title)” was deleted") { $0.delete([id]) }; dismiss() }
                if p.gone == nil { Button("it left the closet instead") { navigator.cover = .leave(id) } }
            } message: { Text("days, washes and outfits forget it too. to keep its history, say that it left the closet instead.") }
        } else { EmptyState(title: "it isn't here any more", text: "").column().page() }
    }
    private func edit(_ p: Piece, saying: String? = nil, _ change: (inout Piece) -> Void) { var p = p; change(&p); library.save([p], saying: saying) }

    private func picture(_ p: Piece, _ c: Closet) -> some View {
        let s = HungPiece.size(p), tall: CGFloat = wide == .regular ? 520 : 340, away = [.basket, .washing, .lent].contains(c.state(p))
        return GeometryReader { g in
            let scale = min((tall - 40) / s.height, (g.size.width - 40) / s.width, 5)
            ZStack(alignment: .top) {
                if p.type.group.hangs { Rod().padding(.horizontal, -10).offset(y: 20 + 3.5 * scale - Rod.height / 2) }
                HungPiece(piece: p, scale: scale).padding(.top, p.type.group.hangs ? 20 : (tall - s.height * scale) / 2).opacity(away ? 0.55 : 1)
            }
            .frame(width: g.size.width, height: tall, alignment: .top)
        }
        .frame(height: tall).background(.field).clipShape(.rect(cornerRadius: 28)).frame(maxWidth: wide == .regular ? 460 : .infinity)
        .accessibilityElement(children: .ignore).accessibilityLabel(p.title).accessibilityAddTraits(.isImage)
    }

    private func words(_ p: Piece, _ c: Closet) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(p.title).font(.serif(.largeTitle)).accessibilityAddTraits(.isHeader)
            let kind = [p.name == nil ? nil : "\(p.color.name) \(p.type.name)", p.brand, p.size.map { "size \($0)" }, p.copies > 1 ? "\(p.copies) of these" : nil].compactMap { $0 }
            if !kind.isEmpty { Text(kind.joined(separator: " · ")).foregroundStyle(.quiet) }
            if p.gone == nil { Text(p.lent.map { "lent to \($0.to.isEmpty ? "someone" : $0.to) since \(Say.day($0.since))" } ?? Say.state(c.state(p))).font(.serif(.title3)).foregroundStyle(c.state(p).isDirty ? Theme.alert : Theme.accent) }
        }
    }

    private func actions(_ p: Piece, _ c: Closet) -> some View {
        let today = navigator.today, worn = c.log(today)?.pieces.contains(id) ?? false, state = c.state(p)
        return VStack(alignment: .leading, spacing: 10) {
            if state == .lent { Button("it's back") { edit(p, saying: "back in the closet") { $0.lent = nil } }.buttonStyle(BigButton()) }
            else { Button { library.toggleWorn(p, on: today) } label: { Label(worn ? "worn today" : "wear it today", systemImage: worn ? "checkmark" : "plus") }.buttonStyle(BigButton(isQuiet: worn)).accessibilityAddTraits(worn ? .isSelected : []) }
            FlowRow {
                Button("on another day") { pickedDay = .now; picksDay = true }.buttonStyle(ChipButton())
                    .popover(isPresented: $picksDay) {
                        VStack { DatePicker("day", selection: $pickedDay, in: ...Date.now, displayedComponents: .date).datePickerStyle(.graphical).labelsHidden().tint(.walnut)
                            Button("worn on this day") { let d = Day(pickedDay); picksDay = false; library.wear([id], on: d, saying: "worn, \(Say.day(d))") }.buttonStyle(BigButton()) }
                            .padding(16).frame(minWidth: 320).background(.paper).presentationCompactAdaptation(.popover)
                    }
                switch state {
                case .washing: Button("back in the closet", systemImage: "hanger") { library.change("back in the closet") { $0.back([id]) } }.buttonStyle(ChipButton())
                case .basket: Button("out of the basket") { library.change("out of the basket") { $0.outOfBasket([id]) } }.buttonStyle(ChipButton()); cleaned
                case .lent, .gone: EmptyView()
                default: Button("into the basket", systemImage: "basket") { library.change("in the basket") { $0.toBasket([id]) } }.buttonStyle(ChipButton()); if c.wearsSinceWash(id) > 0 { cleaned }
                }
            }
        }
    }
    /// For what was washed without telling the app first.
    private var cleaned: some View {
        Menu("it's clean") {
            ForEach(Wash.Method.allCases, id: \.self) { m in Button(m == .aired ? "aired or brushed" : m == .machine ? "washed in the machine" : m == .hand ? "washed by hand" : "dry cleaned") { library.change("clean again") { $0.wash([id], method: m, isDone: true) } } }
        }
        .buttonStyle(ChipButton())
    }

    private func numbers(_ p: Piece, _ c: Closet) -> some View {
        let times = c.timesWorn(p)
        return HStack(alignment: .top, spacing: 8) {
            big("\(times)", times == 1 ? "time worn" : "times worn")
            big(c.lastWorn(id).map { Say.ago($0, from: navigator.today) } ?? "–", "last worn")
            if let cost = c.costPerWear(p) { big(Say.money(cost, library.currency), "for each wear") }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
    private func big(_ v: String, _ name: String) -> some View {
        VStack(alignment: .leading, spacing: 2) { Text(v).font(.serif(.title2)).minimumScaleFactor(0.6).lineLimit(2); Text(name).font(.footnote).foregroundStyle(.quiet) }
            .padding(14).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).background(.block, in: .rect(cornerRadius: 18)).accessibilityElement(children: .combine)
    }

    @ViewBuilder private func facts(_ p: Piece) -> some View {
        let all: [(String, String)] = [("material", p.material), ("seasons", p.seasons.isEmpty ? nil : p.seasons.map(\.rawValue).joined(separator: ", ")), ("kept in", p.place), ("price", p.price.map { Say.money($0, library.currency) }), ("bought", p.bought.map { Say.day($0) }), ("wash after", library.closet.limit(p).map { Say.count($0 / p.copies, "wear") } ?? "never counted")].compactMap { n, v in v.map { (n, $0) } }
        VStack(alignment: .leading, spacing: 0) {
            ForEach(all, id: \.0) { f in HStack(alignment: .firstTextBaseline) { Text(f.0).foregroundStyle(.quiet); Spacer(minLength: 20); Text(f.1).multilineTextAlignment(.trailing) }.frame(minHeight: 46).overlay(alignment: .bottom) { Hair() }.accessibilityElement(children: .combine) }
            if !p.care.isEmpty { CareRow(care: p.care).padding(.top, 18) }
            if let n = p.notes { Text(n).font(.serif(.body)).padding(.top, 18) }
        }
    }

    @ViewBuilder private func history(_ p: Piece, _ c: Closet) -> some View {
        let wears = c.wears(of: id), washes = c.cleanings(of: id)
        if !wears.isEmpty || !washes.isEmpty {
            Block("its days") {
                Weeks(worn: Set(wears.map(\.day)), washed: Set(washes.map(\.day)), today: navigator.today)
                if !washes.isEmpty { Text("washed \(Say.count(washes.count { $0.method != .aired }, "time")), last \(Say.ago(washes.last!.day, from: navigator.today))").font(.subheadline).foregroundStyle(.quiet) }
            }
        }
    }

    @ViewBuilder private func together(_ p: Piece, _ c: Closet) -> some View {
        let outfits = c.outfits.filter { $0.pieces.contains(id) }
        if !outfits.isEmpty {
            Block("outfits with it") {
                ScrollView(.horizontal) { HStack(spacing: 12) { ForEach(outfits) { o in Button { navigator.cover = .outfit(o) } label: { OutfitView(pieces: c.pieces(o.pieces)).padding(10).frame(width: 128, height: 148).background(.field, in: .rect(cornerRadius: 18)) }.buttonStyle(.plain) } } }.scrollIndicators(.hidden).scrollClipDisabled()
            }
        }
    }

    private func gone(_ p: Piece) -> some View {
        let g = p.gone!
        return VStack(alignment: .leading, spacing: 12) {
            Text([g.how.name, g.to.map { "to \($0)" }, Say.day(g.day), g.price.map { "for \(Say.money($0, library.currency))" }].compactMap { $0 }.joined(separator: ", ")).font(.serif(.title3)).foregroundStyle(.walnut)
            Button("it's back in the closet") { edit(p, saying: "back in the closet") { $0.gone = nil } }.buttonStyle(ChipButton())
        }
    }

    private func menu(_ p: Piece, _ c: Closet) -> some View {
        Menu("more", systemImage: "ellipsis") {
            if p.gone == nil {
                Button("another one like it", systemImage: "plus.square.on.square") { var q = p; q.id = UUID(); q.created = .now; q.photo = nil; q.showsPhoto = false; q.basket = nil; q.lent = nil; q.wornBefore = nil; q.isFavorite = false; navigator.cover = .edit(q) }
                if p.lent == nil { Button("lend it", systemImage: "person") { navigator.cover = .lend(id) } }
                Button("it left the closet", systemImage: "door.left.hand.open") { navigator.cover = .leave(id) }
                Divider()
            }
            Button("delete", systemImage: "trash", role: .destructive) { isDeleting = true }
        }
    }
}

/// The last weeks as small squares: filled when worn, with a drop when washed.
private struct Weeks: View {
    let worn: Set<Day>, washed: Set<Day>, today: Day
    @State private var width: CGFloat = 0
    var body: some View {
        let cell: CGFloat = 17, columns = max(Int((width + 4) / (cell + 4)), 1), first = Calendar.current.firstWeekday
        let weekday = (Calendar.current.component(.weekday, from: today.date) - first + 7) % 7, start = today.adding(days: -weekday - (columns - 1) * 7)
        HStack(spacing: 4) {
            ForEach(0..<columns, id: \.self) { w in VStack(spacing: 4) { ForEach(0..<7, id: \.self) { d in
                let day = start.adding(days: w * 7 + d)
                RoundedRectangle(cornerRadius: 4).fill(day > today ? .clear : worn.contains(day) ? Theme.accent : Theme.block).frame(width: cell, height: cell).overlay { if washed.contains(day) { Image(systemName: "drop.fill").font(.system(size: 9)).foregroundStyle(worn.contains(day) ? Theme.onAccent : Theme.accent) } }
            } } }
        }
        .frame(maxWidth: .infinity, alignment: .leading).onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .accessibilityElement(children: .ignore).accessibilityLabel("worn on \(worn.sorted().suffix(6).reversed().map { Say.day($0, from: today) }.joined(separator: ", "))")
    }
}

struct LeaveSheet: View {
    let piece: Piece
    @State private var how: Leaving.How? = .given
    @State private var to: String?
    @State private var price: Double?
    @State private var date = Date.now
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("it goes off the rail and out of the numbers of what you have. its days and washes stay.").foregroundStyle(.quiet)
                    ChipChoice(name: "what happened", selection: $how, options: Leaving.How.allCases.map { ($0, $0.name) }, isOptional: false)
                    DatePicker("when", selection: $date, in: ...Date.now, displayedComponents: .date).foregroundStyle(.quiet).tint(.walnut)
                    if how == .given || how == .sold { LineField(name: "to", text: $to, hint: "optional") }
                    if how == .sold { NumberField(name: "for", value: $price, unit: library.currency.lowercased()) }
                }
                .column().padding(.vertical, 16)
            }
            .page().navigationTitle("leaving the closet").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("cancel", systemImage: "xmark") { dismiss() } } }
            .safeAreaInset(edge: .bottom) { Button("let it go") { let l = Leaving(how: how ?? .given, day: Day(date), to: to, price: price); library.change("“\(piece.title)” left the closet") { $0.leave([piece.id], l) }; dismiss() }.buttonStyle(BigButton()).column().padding(.vertical, 10) }
        }
        .tint(.ink).presentationDetents([.medium, .large])
    }
}

struct LendSheet: View {
    let piece: Piece
    @State private var to: String?
    @State private var date = Date.now
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                LineField(name: "to", text: $to, hint: "a name", known: Array(Set(library.closet.pieces.compactMap(\.lent?.to))).sorted())
                DatePicker("since", selection: $date, in: ...Date.now, displayedComponents: .date).foregroundStyle(.quiet).tint(.walnut)
                Spacer()
                Button("lend it") { let l = Loan(to: to ?? "", since: Day(date)), id = piece.id; library.change("lent\(to.map { " to \($0)" } ?? "")") { c in var e = c.back([id]) + c.outOfBasket([id]); guard var p = c.piece(id) else { return .init() }; p.basket = nil; p.lent = l; e.changed.removeAll { $0.id == id }; e.changed.append(p); return e }; dismiss() }.buttonStyle(BigButton())
            }
            .column().padding(.vertical, 16).page().navigationTitle("lend it").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("cancel", systemImage: "xmark") { dismiss() } } }
        }
        .tint(.ink).presentationDetents([.medium])
    }
}
