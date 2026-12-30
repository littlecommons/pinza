import Model
import SwiftUI

struct OutfitList: View {
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    var body: some View {
        let c = library.closet
        if c.outfits.isEmpty { EmptyState(title: "no outfits yet", text: "when you like what you wear, save it from today's page. then the whole of it is one touch. or put one together with +.").column() }
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 158, maximum: 260), spacing: 14, alignment: .top)], spacing: 20) {
            ForEach(c.outfitsForToday, id: \.outfit.id) { o in
                let p = c.pieces(o.outfit.pieces)
                Button { navigator.cover = .outfit(o.outfit) } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        OutfitView(pieces: p).padding(14).frame(height: 210).frame(maxWidth: .infinity).background(.deep, in: .rect(cornerRadius: 22))
                        VStack(alignment: .leading, spacing: 1) { if let n = o.outfit.name { Text(n).font(.serif(.headline)) }; let days = c.daysWorn(o.outfit); Text(days.last.map { "worn \(Say.count(days.count, "time")), last \(Say.ago($0, from: navigator.today))" } ?? "not worn yet").font(.footnote).foregroundStyle(.fieldQuiet) }.multilineTextAlignment(.leading)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .contextMenu { Button("wear it today", systemImage: "checkmark.circle") { library.wear(o.outfit.pieces, on: navigator.today, saying: "worn today") }; Button("delete the outfit", systemImage: "trash", role: .destructive) { library.change("the outfit was deleted. its pieces are still here") { _ in .init(removed: [o.outfit]) } } }
            }
        }
        .column(1060)
    }
}

struct OutfitEditor: View {
    let outfit: Outfit?
    @State private var pieces: [UUID] = []
    @State private var name: String?
    @State private var picks = false
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            let c = library.closet, p = c.pieces(pieces)
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Button { picks = true } label: { Group { if p.isEmpty { Text("choose the pieces").font(.serif(.title2)).frame(maxWidth: .infinity, minHeight: 200) } else { OutfitView(pieces: p).padding(18).frame(height: 330) } }.background(.field, in: .rect(cornerRadius: 26)).contentShape(.rect) }.buttonStyle(.plain).accessibilityHint("chooses the pieces")
                    LineField(name: "name", text: $name, hint: "optional")
                    if let outfit {
                        FlowRow {
                            Button("other pieces") { picks = true }
                            Button("wear it today") { library.wear(outfit.pieces, on: navigator.today, saying: "worn today"); dismiss() }
                            Button("delete") { library.change("the outfit was deleted. its pieces are still here") { _ in .init(removed: [outfit]) }; dismiss() }
                        }.buttonStyle(ChipButton())
                        let days = c.daysWorn(outfit); if !days.isEmpty { Text("worn on \(days.suffix(5).reversed().map { Say.day($0, from: navigator.today) }.joined(separator: ", "))").foregroundStyle(.quiet) }
                    }
                }
                .column(1060).padding(.vertical, 12)
            }
            .page().navigationTitle(outfit == nil ? "a new outfit" : "outfit").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("cancel", systemImage: "xmark") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("save") { var o = outfit ?? Outfit(pieces: []); o.pieces = pieces; o.name = name?.trimmingCharacters(in: .whitespaces); library.save([o], saying: "saved"); dismiss() }.disabled(pieces.isEmpty) }
            }
            .sheet(isPresented: $picks) { PiecePicker(title: "an outfit", done: "together", chosen: pieces, choices: library.closet.present) { ids in withAnimation { pieces = ids } } }
        }
        .tint(.ink).onAppear { if pieces.isEmpty { pieces = outfit?.pieces ?? []; name = outfit?.name; picks = outfit == nil && !Rehearsals.has("-ready") } }
    }
}

// MARK: - Trips

struct TripList: View {
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    var body: some View {
        let trips = library.closet.trips
        VStack(spacing: 12) {
            if trips.isEmpty { EmptyState(title: "no trips", text: "make a list of what comes along, and tick it off while you pack. a list can be used again.") }
            ForEach(trips) { t in
                NavigationLink(value: Navigator.Place.trip(t.id)) {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) { Text(t.name.isEmpty ? "a trip" : t.name).font(.serif(.title3)); Text([t.from.map { Say.day($0) }, t.days.map { Say.count($0, "day") }, t.total > 0 ? "\(t.packed) of \(t.total) packed" : nil].compactMap { $0 }.joined(separator: " · ")).font(.subheadline).foregroundStyle(.fieldQuiet) }.multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        HStack(spacing: -14) { ForEach(library.closet.pieces(t.pieces.prefix(4).map(\.piece))) { FittedPiece(piece: $0).frame(width: 46, height: 54) } }
                    }
                    .padding(16).background(.deep, in: .rect(cornerRadius: 22)).contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .column()
    }
}

struct TripEditor: View {
    let trip: Trip?
    @State private var name: String?
    @State private var hasDays = false
    @State private var from = Date.now
    @State private var to = Date.now.addingTimeInterval(86400 * 3)
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                LineField(name: "where to", text: $name)
                Toggle("with days", isOn: $hasDays.animation()).tint(.walnut)
                if hasDays { DatePicker("from", selection: $from, displayedComponents: .date).tint(.walnut); DatePicker("until", selection: $to, in: from..., displayedComponents: .date).tint(.walnut) }
                Spacer()
            }
            .column().padding(.vertical, 16).page().navigationTitle(trip == nil ? "a new trip" : "trip").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("cancel", systemImage: "xmark") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("save") { var t = trip ?? Trip(name: ""); t.name = name ?? ""; t.from = hasDays ? Day(from) : nil; t.to = hasDays ? Day(max(from, to)) : nil; library.save([t]); dismiss(); if trip == nil { navigator.open(.trip(t.id)) } } }
            }
        }
        .tint(.ink).presentationDetents([.medium]).onAppear { if let trip { name = trip.name; hasDays = trip.from != nil; from = trip.from?.date ?? from; to = trip.to?.date ?? to } }
    }
}

/// What comes along. A touch packs it.
struct TripPage: View {
    let id: UUID
    @State private var more = ""
    @FocusState private var isTyping: Bool
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let c = library.closet
        if let t = c.trips.first(where: { $0.id == id }) {
            let pieces = c.pieces(t.pieces.map(\.piece)), packed = Set(t.pieces.filter(\.isPacked).map(\.piece)), dirty = pieces.filter { !packed.contains($0.id) && c.state($0).isDirty }
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 6) {
                        if let f = t.from { Text([Say.day(f), t.days.map { Say.count($0, "day") }].compactMap { $0 }.joined(separator: ", ")).foregroundStyle(.fieldQuiet) }
                        if t.total > 0 { Text(t.packed == t.total ? "everything is packed" : "\(t.packed) of \(t.total) packed").font(.serif(.title2)) }
                        ProgressView(value: Double(t.packed), total: Double(max(t.total, 1))).tint(.walnut)
                    }.column()
                    if !dirty.isEmpty { VStack(alignment: .leading, spacing: 10) { Text("\(Say.count(dirty.count, "piece")) \(dirty.count == 1 ? "needs" : "need") a wash before you leave: \(dirty.map(\.title).joined(separator: ", ")).").frame(maxWidth: .infinity, alignment: .leading); let waiting = dirty.filter { c.state($0) == .due }; if !waiting.isEmpty { Button("into the basket", systemImage: "basket") { library.change("in the basket") { $0.toBasket(waiting.map(\.id)) } }.buttonStyle(ChipButton(rest: Theme.field)) } }.padding(16).background(.deep, in: .rect(cornerRadius: 20)).column() }
                    if pieces.isEmpty { Button("choose what comes along") { navigator.cover = .packing(id) }.buttonStyle(BigButton()).column() } else {
                        Rails(pieces: pieces, action: .init(tap: { p in edit { t in if let i = t.pieces.firstIndex(where: { $0.piece == p.id }) { t.pieces[i].isPacked.toggle() } } }, isChosen: { packed.contains($0.id) }, hint: "packs it"))
                        Button("add or take out") { navigator.cover = .packing(id) }.buttonStyle(ChipButton(rest: Theme.deep)).column()
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        Text("other things").font(.serif(.title3)).padding(.bottom, 6)
                        ForEach(t.extras) { e in
                            HStack { Button { edit { t in if let i = t.extras.firstIndex(where: { $0.id == e.id }) { t.extras[i].isPacked.toggle() } } } label: { HStack(spacing: 12) { Image(systemName: e.isPacked ? "checkmark.circle.fill" : "circle").font(.title3).foregroundStyle(.walnut); Text(e.text).strikethrough(e.isPacked); Spacer() }.frame(minHeight: 48).contentShape(.rect) }.accessibilityAddTraits(e.isPacked ? .isSelected : [])
                                Button("remove \(e.text)", systemImage: "xmark") { edit { $0.extras.removeAll { $0.id == e.id } } }.labelStyle(.iconOnly).font(.footnote).frame(width: 44, height: 44) }.buttonStyle(.plain)
                        }
                        TextField("a charger, a toothbrush", text: $more).focused($isTyping).submitLabel(.next).frame(minHeight: 48).overlay(alignment: .bottom) { Rectangle().fill(.walnut).frame(height: 1) }
                            .onSubmit { let w = more.trimmingCharacters(in: .whitespaces); if !w.isEmpty { edit { $0.extras.append(.init(w)) }; more = ""; isTyping = true } }
                    }.column()
                }
                .padding(.vertical, 10).padding(.bottom, 80)
            }
            .page(Theme.field).navigationTitle(t.name.isEmpty ? "a trip" : t.name)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Menu("more", systemImage: "ellipsis") {
                Button("name and days", systemImage: "pencil") { navigator.cover = .trip(t) }
                Button("unpack everything", systemImage: "arrow.counterclockwise") { edit("ready to pack again") { t in for i in t.pieces.indices { t.pieces[i].isPacked = false }; for i in t.extras.indices { t.extras[i].isPacked = false } } }
                Button("delete the list", systemImage: "trash", role: .destructive) { library.change("the list was deleted") { _ in .init(removed: [t]) }; dismiss() }
            } } }
        }
    }
    private func edit(_ text: String? = nil, _ change: @escaping (inout Trip) -> Void) { library.change(text) { c in guard var t = c.trips.first(where: { $0.id == id }) else { return .init() }; change(&t); return .init(changed: [t]) } }
}
