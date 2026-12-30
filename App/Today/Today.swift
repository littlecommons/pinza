import Model
import SwiftUI

/// What is worn today, or on another of the last days. A touch on a piece is all it takes.
struct TodayScreen: View {
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @State private var chosen: Day?
    var body: some View {
        let day = chosen ?? navigator.today
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let t = library.trouble { Label(t, systemImage: "exclamationmark.triangle").foregroundStyle(.alert).column() }
                if library.isLoaded, library.closet.present.isEmpty { FirstDay() } else if library.isLoaded {
                    DayStrip(today: navigator.today, selection: Binding(get: { day }, set: { chosen = $0 == navigator.today ? nil : $0 }))
                    DayBoard(day: day)
                }
            }
            .padding(.top, 4).padding(.bottom, 90)
        }
        .page().navigationTitle(day == navigator.today ? "today" : Say.day(day, from: navigator.today))
        .toolbar { ToolbarItem(placement: .topBarTrailing) { CornerMark() }.sharedBackgroundVisibility(.hidden) }
        .onChange(of: navigator.today) { chosen = nil }
    }
}

/// Before there is anything to wear.
private struct FirstDay: View {
    var body: some View { EmptyCloset().padding(.vertical, 28).background(.field, in: .rect(cornerRadius: 28)).clipShape(.rect(cornerRadius: 28)).column(1060) }
}

/// The last two weeks. A filled day has something written down.
private struct DayStrip: View {
    let today: Day
    @Binding var selection: Day
    @Environment(Library.self) private var library
    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 4) {
                ForEach((0..<14).reversed(), id: \.self) { n in
                    let d = today.adding(days: -n), on = d == selection, has = !(library.closet.log(d)?.worn.isEmpty ?? true)
                    Button { withAnimation(.snappy) { selection = d } } label: {
                        VStack(spacing: 5) {
                            Text(d.date.formatted(.dateTime.weekday(.narrow)).lowercased()).font(.caption).foregroundStyle(.quiet)
                            Text("\(d.day)").font(.serif(.headline)).foregroundStyle(on ? Theme.onAccent : Theme.ink).frame(width: 38, height: 38).background(on ? Theme.accent : has ? Theme.field : .clear, in: .circle).overlay { if !has, !on { Circle().strokeBorder(Theme.line, lineWidth: 1.5) } }
                        }
                        .frame(width: 44, height: 66).contentShape(.rect)
                    }
                    .buttonStyle(.plain).accessibilityLabel(Say.day(d, from: today)).accessibilityValue(has ? Say.count(library.closet.log(d)!.worn.count, "piece") : "nothing written down").accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(.horizontal, Theme.edge - 4)
        }
        .defaultScrollAnchor(.trailing).defaultScrollAnchor(.leading, for: .alignment).scrollIndicators(.hidden).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

/// One day: what was worn, laid out, and the closet below to take from. The diary uses it too.
struct DayBoard: View {
    let day: Day
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @Environment(\.horizontalSizeClass) private var wide
    @Environment(\.dynamicTypeSize) private var type
    @State private var note = ""
    @State private var hasNote = false
    /// How the shelves were when the day was opened. They keep it, so that nothing moves away under a finger.
    @State private var order: [Shelf: [UUID]] = [:]
    @FocusState private var isWriting: Bool

    var body: some View {
        let c = library.closet, log = c.log(day), worn = c.pieces(log?.pieces ?? []), isToday = day == navigator.today
        VStack(alignment: .leading, spacing: 26) {
            VStack(spacing: 0) {
                if worn.isEmpty {
                    VStack(spacing: 0) {
                        if !type.isAccessibilitySize { Color.clear.frame(height: 40).overlay { HStack(spacing: 22) { ForEach(0..<18, id: \.self) { _ in Hanger(group: .tops, scale: 1.45) } }.fixedSize() }.background(alignment: .top) { Rod().padding(.horizontal, -10).offset(y: 3.5 * 1.45 - Rod.height / 2) }.padding(.top, 34).accessibilityHidden(true) }
                    VStack(spacing: 8) { Text(isToday ? "what are you wearing?" : "what did you wear?").font(.serif(.title)); Text("touch a piece below, or an outfit.").foregroundStyle(.fieldQuiet) }.minimumScaleFactor(0.6)
                        .multilineTextAlignment(.center).padding(24).frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                } else {
                    OutfitView(pieces: worn, limit: 3.2) { navigator.open(.piece($0.id)) }.padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 12).id(day)
                    actions(worn, isToday)
                }
            }
            // Always as tall, so that the shelves below stay where they are when the first piece is touched.
            .frame(height: wide == .regular ? 380 : 280).background(.field).clipShape(.rect(cornerRadius: 28)).column(1060)
            if hasNote || !(log?.note ?? "").isEmpty {
                TextField("a note about the day", text: $note, axis: .vertical).lineLimit(1...5).focused($isWriting).font(.serif(.body)).padding(.vertical, 8)
                    .overlay(alignment: .bottom) { Rectangle().fill(isWriting ? Theme.accent : Theme.line).frame(height: isWriting ? 2 : 1) }.column(1060)
                    .toolbar { if isWriting { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("done") { isWriting = false } } } }
            }
            outfits(c, worn)
            shelves(c, worn)
        }
        .onAppear { note = log?.note ?? ""; arrange() }
        .onChange(of: c.present.map(\.id)) { arrange() }
        .onChange(of: day) { old, _ in keep(old); note = c.log(day)?.note ?? ""; hasNote = false; arrange() }
        .onChange(of: isWriting) { if !isWriting { keep(day) } }
        .onDisappear { keep(day) }
    }
    private func arrange() { order = Dictionary(uniqueKeysWithValues: Shelf.allCases.map { ($0, library.closet.shelf($0, on: day).map(\.id)) }) }
    private func keep(_ d: Day) { let t = note; if t != library.closet.log(d)?.note ?? "" { library.change { $0.note(t, on: d) } } }

    private func actions(_ worn: [Piece], _ isToday: Bool) -> some View {
        let ids = worn.map(\.id), c = library.closet, saved = c.outfit(of: ids)
        return ScrollView(.horizontal) {
            HStack(spacing: 8) {
                if worn.count > 1 {
                    if let saved { Label(saved.name ?? "saved outfit", systemImage: "bookmark.fill").font(.subheadline.weight(.medium)).padding(.horizontal, 14).frame(minHeight: 44) }
                    else { Button("save as outfit", systemImage: "bookmark") { library.save([Outfit(pieces: ids)], saying: "saved with your outfits") }.buttonStyle(ChipButton(rest: Theme.deep)) }
                }
                let dirty = worn.filter { c.limit($0) != nil && c.state($0) != .basket && c.state($0) != .washing }
                if isToday, !dirty.isEmpty {
                    Menu {
                        let due = dirty.filter { c.state($0) == .due }
                        if !due.isEmpty, due.count < dirty.count { Button("what needs a wash (\(due.count))") { basket(due) } }
                        Button("everything washable (\(dirty.count))") { basket(dirty) }
                        Divider(); ForEach(dirty) { p in Button(p.title) { basket([p]) } }
                    } label: { Label("into the basket", systemImage: "basket") }.buttonStyle(ChipButton(rest: Theme.deep))
                }
                if note.isEmpty, !hasNote { Button("note", systemImage: "pencil") { withAnimation(.snappy) { hasNote = true }; Task { try? await Task.sleep(for: .milliseconds(60)); isWriting = true } }.buttonStyle(ChipButton(rest: Theme.deep)) }
                Button("clear", systemImage: "xmark") { library.change("the day is empty again") { $0.unwear(ids, on: day) } }.buttonStyle(ChipButton(rest: Theme.deep))
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden).padding(.bottom, 16)
    }
    private func basket(_ p: [Piece]) { library.change("\(Say.count(p.count, "piece")) in the basket") { $0.toBasket(p.map(\.id)) } }

    @ViewBuilder private func outfits(_ c: Closet, _ worn: [Piece]) -> some View {
        let all = c.outfitsForToday, ids = Set(worn.map(\.id)), before = c.log(day.adding(days: -1)).map { c.pieces($0.pieces).filter { $0.gone == nil } } ?? []
        if !all.isEmpty || !before.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("outfits").font(.serif(.title3)).padding(.horizontal, Theme.edge).accessibilityAddTraits(.isHeader)
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 12) {
                        if !before.isEmpty { card(before, day == navigator.today ? "the same as yesterday" : "the same as the day before", isOn: before.allSatisfy { ids.contains($0.id) }, missing: []) }
                        ForEach(all, id: \.outfit.id) { o in let p = c.pieces(o.outfit.pieces).filter { $0.gone == nil }; card(p, o.outfit.name ?? "", isOn: p.allSatisfy { ids.contains($0.id) }, missing: day == navigator.today && !p.allSatisfy { ids.contains($0.id) } ? o.missing : []) }
                    }
                    .padding(.horizontal, Theme.edge)
                }
                .scrollIndicators(.hidden)
            }
        }
    }
    private func card(_ p: [Piece], _ name: String, isOn: Bool, missing: [Piece]) -> some View {
        Button { let ids = p.map(\.id); if isOn { library.change { $0.unwear(ids, on: day) } } else { library.wear(ids, on: day) } } label: {
            VStack(alignment: .leading, spacing: 6) {
                OutfitView(pieces: p).padding(9).frame(width: 108, height: 124).background(.field, in: .rect(cornerRadius: 18)).overlay(alignment: .top) { if isOn { Clothespin().offset(y: -8) } }
                let words = missing.isEmpty ? name : [name, "\(missing.count) not ready"].filter { !$0.isEmpty }.joined(separator: ", ")
                if !words.isEmpty { Text(words).font(.footnote).foregroundStyle(.quiet).lineLimit(2).multilineTextAlignment(.leading).frame(width: 108, alignment: .leading) }
            }
            .padding(.top, 8).contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityLabel([name, p.map(\.title).joined(separator: ", ")].filter { !$0.isEmpty }.joined(separator: ": ")).accessibilityAddTraits(isOn ? .isSelected : []).accessibilityHint(isOn ? "takes it off this day" : "wears all of it")
    }

    private func shelves(_ c: Closet, _ worn: [Piece]) -> some View {
        let ids = Set(worn.map(\.id))
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Shelf.allCases, id: \.self) { s in
                let here = c.pieces(order[s] ?? []).filter { ids.contains($0.id) || c.state($0) != .lent }
                if !here.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(s.name).font(.serif(.title3)).padding(.horizontal, Theme.edge).accessibilityAddTraits(.isHeader)
                        Rail(shelf: s, pieces: here, size: 0.85, action: .init(tap: { p in library.toggleWorn(p, on: day) }, isChosen: { ids.contains($0.id) }, isAway: { !ids.contains($0.id) && day == navigator.today && [.basket, .washing].contains(c.state($0)) }, hint: ids.isEmpty ? "wears it" : "puts it on or takes it off"))
                    }
                    .padding(.vertical, 14)
                }
            }
        }
        .padding(.vertical, 12).background(.field)
    }
}

/// A day from the diary, on a page of its own.
struct DayPage: View {
    let day: Day
    @Environment(Library.self) private var library
    var body: some View { ScrollView { Group { if library.closet.pieces.isEmpty { FirstDay() } else { DayBoard(day: day) } }.padding(.top, 8).padding(.bottom, 90) }.page().navigationTitle(day.date.formatted(.dateTime.weekday(.wide).day().month(.wide)).lowercased()).navigationBarTitleDisplayMode(.inline) }
}
