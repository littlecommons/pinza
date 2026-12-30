import Model
import SwiftUI

/// The closet itself: everything on its rail or shelf.
struct ClosetScreen: View {
    enum Section: String, CaseIterable { case clothes, outfits, trips }
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @State private var finder = Finder()
    @State private var isSearching = false
    @FocusState private var isTyping: Bool

    var body: some View {
        @Bindable var navigator = navigator
        let c = library.closet
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if let t = library.trouble { Label(t, systemImage: "exclamationmark.triangle").foregroundStyle(.alert).column() }
                SectionTabs(selection: $navigator.section)
                switch navigator.section {
                case .outfits: OutfitList()
                case .trips: TripList()
                case .clothes: if c.present.isEmpty { if library.isLoaded { EmptyCloset() } } else { if isSearching { search }; filters; clothes(c) }
                }
            }
            .padding(.top, 4).padding(.bottom, 90)
        }
        .page(Theme.field).navigationTitle("closet")
        .toolbar {
            if navigator.section == .clothes, !c.present.isEmpty { ToolbarItem(placement: .topBarTrailing) { Button("find", systemImage: "magnifyingglass") { withAnimation(.snappy) { isSearching.toggle(); if !isSearching { finder.text = "" } }; isTyping = isSearching } } }
            ToolbarItem(placement: .topBarTrailing) {
                switch navigator.section {
                case .clothes: Menu("add", systemImage: "plus") { Button("draw it", systemImage: "scribble") { navigator.cover = .add }; Button("from photos", systemImage: "photo.on.rectangle") { navigator.cover = .photos } } primaryAction: { navigator.cover = .add }.accessibilityIdentifier("add")
                case .outfits: Button("new outfit", systemImage: "plus") { navigator.cover = .outfit(nil) }.disabled(c.present.isEmpty)
                case .trips: Button("new trip", systemImage: "plus") { navigator.cover = .trip(nil) }
                }
            }
        }
    }

    private var search: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(.fieldQuiet).accessibilityHidden(true)
            TextField("name, color, brand, place", text: $finder.text).focused($isTyping).submitLabel(.done).autocorrectionDisabled().accessibilityLabel("find a piece")
            Button("stop searching", systemImage: "xmark") { withAnimation(.snappy) { finder.text = ""; isSearching = false } }.labelStyle(.iconOnly).font(.footnote.weight(.bold)).frame(width: 44, height: 44).buttonStyle(.plain)
        }
        .padding(.leading, 14).background(.deep, in: .rect(cornerRadius: 14)).padding(.horizontal, Theme.edge)
    }

    @ViewBuilder private func clothes(_ c: Closet) -> some View {
        let action = RailAction(tap: { navigator.open(.piece($0.id)) }, isAway: { [.basket, .washing, .lent].contains(c.state($0)) }, hint: "opens it")
        if finder.isActive || finder.order != .kind {
            let found = finder.find(in: c, on: navigator.today)
            if found.isEmpty { EmptyState(title: "nothing like that", text: "try fewer words or filters.").column() } else {
                Text(Say.count(found.count, "piece")).foregroundStyle(.fieldQuiet).padding(.horizontal, Theme.edge)
                Rails(pieces: found, action: action)
            }
        } else {
            VStack(alignment: .leading, spacing: 22) {
                ForEach(Shelf.allCases, id: \.self) { s in
                    let here = Finder(groups: [s]).find(in: c)
                    if !here.isEmpty {
                        VStack(alignment: .leading, spacing: 14) {
                            Button { navigator.open(.shelf(s)) } label: {
                                HStack(alignment: .firstTextBaseline, spacing: 8) { Text(s.name).font(.serif(.title2)); Text("\(here.count)").foregroundStyle(.fieldQuiet); Spacer(); Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(.fieldQuiet) }
                                    .padding(.horizontal, Theme.edge).frame(minHeight: 44).contentShape(.rect)
                            }
                            .buttonStyle(.plain).accessibilityLabel("\(s.name), \(Say.count(here.count, "piece"))").accessibilityHint("shows all of them").accessibilityAddTraits(.isHeader)
                            Rail(shelf: s, pieces: here, action: action)
                        }
                    }
                }
            }
        }
    }

    private var filters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                if finder.filters > 0 || finder.order != .kind { Button("clear", systemImage: "xmark") { withAnimation { let t = finder.text; finder = Finder(); finder.text = t } }.labelStyle(.iconOnly).buttonStyle(ChipButton(isOn: true)) }
                Menu { Picker("order", selection: $finder.order.animation()) { ForEach(Finder.Order.allCases, id: \.self) { Text($0.name).tag($0) } } } label: { Label(finder.order == .kind ? "by kind" : finder.order.name, systemImage: "arrow.up.arrow.down") }.buttonStyle(ChipButton(isOn: finder.order != .kind, rest: Theme.deep))
                ForEach(Finder.Status.allCases, id: \.self) { s in
                    let on = finder.status.contains(s)
                    Button(s.name) { withAnimation { finder.status = on ? [] : [s] } }.buttonStyle(ChipButton(isOn: on, rest: Theme.deep)).accessibilityAddTraits(on ? .isSelected : [])
                }
                let families = Set(library.closet.present.map(\.color.family))
                ForEach(Tint.Family.allCases.filter(families.contains), id: \.self) { f in
                    let on = finder.families.contains(f)
                    Button { withAnimation { if on { finder.families.remove(f) } else { finder.families.insert(f) } } } label: { ColorDot(tint: f.sample, isOn: on) }.buttonStyle(.plain).accessibilityLabel(f.name).accessibilityAddTraits(on ? .isSelected : [])
                }
                Menu { ForEach(Season.allCases, id: \.self) { s in Toggle(s.rawValue, isOn: Binding(get: { finder.seasons.contains(s) }, set: { on in withAnimation { finder.seasons = on ? [s] : [] } })) } } label: { Text(finder.seasons.first?.rawValue ?? "season") }.buttonStyle(ChipButton(isOn: !finder.seasons.isEmpty, rest: Theme.deep))
            }
            .padding(.horizontal, Theme.edge)
        }
        .scrollIndicators(.hidden)
    }
}

/// The three parts of the closet, as words.
private struct SectionTabs: View {
    @Binding var selection: ClosetScreen.Section
    var body: some View {
        ScrollView(.horizontal) { HStack(spacing: 22) {
            ForEach(ClosetScreen.Section.allCases, id: \.self) { s in
                let on = s == selection
                Button { withAnimation(.snappy) { selection = s } } label: { Text(s.rawValue).font(.serif(.title3)).fixedSize().foregroundStyle(on ? Theme.ink : Theme.fieldQuiet).padding(.vertical, 8).overlay(alignment: .bottom) { Capsule().fill(on ? Theme.accent : .clear).frame(height: 3) }.frame(minHeight: 44).contentShape(.rect) }
                    .buttonStyle(.plain).accessibilityAddTraits(on ? [.isSelected] : [])
            }
        }
        .padding(.horizontal, Theme.edge) }.scrollIndicators(.hidden)
    }
}

struct ColorDot: View {
    let tint: Tint
    var isOn = false
    var size: CGFloat = 32
    var body: some View {
        Circle().fill(Color(tint)).overlay { Circle().strokeBorder(Theme.ink.opacity(0.22), lineWidth: 1) }.frame(width: size, height: size)
            .overlay { if isOn { Circle().stroke(Theme.ink, lineWidth: 2.5).padding(-4) } }.frame(width: size + 12, height: 44).contentShape(.rect)
    }
}

/// A new closet: hangers that wait.
struct EmptyCloset: View {
    @Environment(Navigator.self) private var navigator
    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            Color.clear.frame(height: 27 * 1.5).frame(maxWidth: .infinity).overlay(alignment: .leading) { HStack(spacing: 26) { ForEach(0..<16, id: \.self) { _ in Hanger(group: .tops, scale: 1.5) } }.fixedSize() }.clipped()
                .background(alignment: .top) { Rod().padding(.leading, -10).padding(.trailing, -200).offset(y: 3.5 * 1.5 - Rod.height / 2) }.accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 10) {
                Text("hang something up").font(.serif(.largeTitle))
                Text("start with what you wear this week. draw a piece in a few touches, or take photos of many at once. everything else about it can wait.").foregroundStyle(.fieldQuiet)
            }
            .column()
            VStack(spacing: 10) {
                Button("draw a piece") { navigator.cover = .add }.buttonStyle(BigButton())
                Button("use photos") { navigator.cover = .photos }.buttonStyle(BigButton(isQuiet: true))
            }
            .column(520)
        }
        .padding(.top, 10)
    }
}

/// Everything on one shelf, by kind.
struct ShelfPage: View {
    let shelf: Shelf
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    var body: some View {
        let c = library.closet
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 30) {
                ForEach(Kind.allCases.filter { $0.group == shelf }) { k in
                    let here = Finder(kinds: [k]).find(in: c)
                    if !here.isEmpty { VStack(alignment: .leading, spacing: 14) { Text("\(k.plural) \(Text("\(here.count)").foregroundStyle(.fieldQuiet))").font(.serif(.title3)).padding(.horizontal, Theme.edge).accessibilityAddTraits(.isHeader); Rails(pieces: here, action: .init(tap: { navigator.open(.piece($0.id)) }, isAway: { [.basket, .washing, .lent].contains(c.state($0)) }, hint: "opens it")) } }
                }
            }
            .padding(.vertical, 12).padding(.bottom, 80)
        }
        .page(Theme.field).navigationTitle(shelf.name)
    }
}

/// What hasn't been worn for long, longest first.
struct RestingPage: View {
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    var body: some View {
        let c = library.closet, n = c.numbers(on: navigator.today)
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text(n.resting.isEmpty ? "everything here was worn or added in the last three months." : "not worn for three months or more, as far as this closet knows. wear them, lend them, or let them go.").foregroundStyle(.fieldQuiet).column()
                Rails(pieces: c.pieces(n.resting), action: .init(tap: { navigator.open(.piece($0.id)) }, hint: "opens it"))
            }
            .padding(.vertical, 12).padding(.bottom, 80)
        }
        .page(Theme.field).navigationTitle("not worn for long")
    }
}

/// What left the closet, with its history.
struct GonePage: View {
    @Environment(Library.self) private var library
    var body: some View {
        let gone = library.closet.pieces.filter { $0.gone != nil }.sorted { $0.gone!.day > $1.gone!.day }
        ScrollView {
            VStack(spacing: 0) {
                if gone.isEmpty { EmptyState(title: "nothing left yet", text: "what you give away, sell or wear out comes here, with everything you wrote about it.") }
                ForEach(gone) { p in NavigationLink(value: Navigator.Place.piece(p.id)) { PieceRow(piece: p, detail: "\(p.gone!.how.name), \(Say.day(p.gone!.day))") }.buttonStyle(.plain) }
            }
            .column().padding(.bottom, 80)
        }
        .page().navigationTitle("left the closet")
    }
}

struct PieceRow: View {
    let piece: Piece
    var detail: String
    var body: some View {
        HStack(spacing: 14) {
            FittedPiece(piece: piece).padding(6).frame(width: 60, height: 60).background(.field, in: .rect(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 2) { Text(piece.title).font(.headline); Text(detail).font(.subheadline).foregroundStyle(.quiet) }.multilineTextAlignment(.leading)
            Spacer(minLength: 0); Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(.quiet).accessibilityHidden(true)
        }
        .frame(minHeight: 76).contentShape(.rect).overlay(alignment: .bottom) { Hair() }.accessibilityElement(children: .combine)
    }
}
