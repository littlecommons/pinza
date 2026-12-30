import Model
import SwiftUI

/// Everything that changes how a drawing looks. Only what makes sense for the kind is offered.
struct Designer: View {
    @Binding var piece: Piece
    /// Goes up with every piece that was hung up. A new piece takes what's usual for its kind, except for what was chosen since.
    var round: Int?
    @State private var chose = (color: false, look: false)
    /// A color was chosen for the pattern rather than the fabric.
    @State private var paintsSecond = false
    @State private var shelf: Shelf?
    @ScaledMetric(relativeTo: .caption) private var tile = 84.0
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            kinds
            colors
            let k = piece.type
            if k.patterns.count > 1 { ChipChoice(name: "pattern", selection: Binding(get: { piece.pattern }, set: { p in piece.pattern = p ?? .plain; if piece.pattern == .plain { paintsSecond = false } }), options: k.patterns.map { ($0, $0.name) }, isOptional: false) }
            if k.sleeves.count > 1 { ChipChoice(name: "sleeves", selection: $piece.cut.sleeve, options: k.sleeves.map { ($0, $0.name.replacingOccurrences(of: " sleeves", with: "")) }, isOptional: false) }
            if k.necks.count > 1 { ChipChoice(name: "neck", selection: $piece.cut.neck, options: k.necks.map { ($0, $0.name) }, isOptional: false) }
            if k.lengths.count > 1 { ChipChoice(name: "length", selection: $piece.cut.length, options: k.lengths.sorted { order($0) < order($1) }.map { ($0, $0.name(for: k)) }, isOptional: false) }
            if k.fits.count > 1 { ChipChoice(name: "cut", selection: $piece.cut.fit, options: k.fits.map { ($0, $0.name) }, isOptional: false) }
            if k.fronts.count > 1 { ChipChoice(name: "front", selection: $piece.cut.front, options: k.fronts.map { ($0, $0.name) }, isOptional: false) }
        }
    }
    private func become(_ k: Kind) {
        let hadUsual = piece.colors == [piece.type.usualColor]
        piece.become(k)
        if hadUsual || round != nil && !chose.color { piece.colors = [k.usualColor] }
        if round != nil, !chose.look { piece.cut = k.usualCut; piece.pattern = .plain }
    }
    private func order(_ l: Length) -> Int { Length.allCases.firstIndex(of: l)! }

    private var kinds: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) { ForEach(Shelf.allCases, id: \.self) { s in let on = s == (shelf ?? piece.type.group); Button(s.name) { withAnimation(.snappy) { shelf = s } }.buttonStyle(ChipButton(isOn: on)).accessibilityAddTraits(on ? .isSelected : []) } }.padding(.horizontal, Theme.edge)
            }
            .scrollIndicators(.hidden).padding(.horizontal, -Theme.edge)
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(Kind.allCases.filter { $0.group == shelf ?? piece.type.group }) { k in
                        let on = k == piece.type
                        Button { withAnimation(.snappy) { become(k) } } label: {
                            VStack(spacing: 6) { FittedPiece(piece: Piece(k, colors: on ? piece.colors : nil)).frame(width: 62, height: 62); Text(k.name).font(.caption).lineLimit(1).minimumScaleFactor(0.8) }
                                .padding(8).frame(width: min(tile, 160)).background(.field, in: .rect(cornerRadius: 16)).overlay { if on { RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.accent, lineWidth: 2.5) } }.contentShape(.rect)
                        }
                        .buttonStyle(.plain).accessibilityLabel(k.name).accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, Theme.edge)
            }
            .scrollIndicators(.hidden).padding(.horizontal, -Theme.edge)
        }
        .onChange(of: piece.type) { shelf = nil }
        .onChange(of: piece.cut) { old, new in if new != piece.type.usualCut { chose.look = true } }
        .onChange(of: piece.pattern) { if piece.pattern != .plain { chose.look = true } }
        .onChange(of: round) { chose = (false, false) }
    }

    private var colors: some View {
        VStack(alignment: .leading, spacing: 8) {
            let two = piece.pattern != .plain && piece.pattern != .knit || [.hat, .watch, .jewelry].contains(piece.type), second = two && paintsSecond
            HStack {
                Text(second ? piece.second.name : piece.color.name).font(.subheadline).foregroundStyle(.quiet).contentTransition(.opacity)
                Spacer()
                if two { Picker("which color", selection: $paintsSecond) { Text("main").tag(false); Text("second").tag(true) }.pickerStyle(.segmented).fixedSize() }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 38, maximum: 48), spacing: 2)], spacing: 0) {
                ForEach(Tint.palette) { s in let on = (second ? piece.second : piece.color) == s.tint; Button { paint(s.tint, second) } label: { ColorDot(tint: s.tint, isOn: on, size: 28).frame(width: 38) }.buttonStyle(.plain).accessibilityLabel(s.name).accessibilityAddTraits(on ? .isSelected : []) }
                ColorPicker("another color", selection: Binding(get: { Color(second ? piece.second : piece.color) }, set: { paint(Tint($0), second) }), supportsOpacity: false).labelsHidden().frame(width: 38, height: 44)
            }
        }
    }
    private func paint(_ t: Tint, _ second: Bool) { chose.color = true; withAnimation(.snappy) { if second { piece.colors = [piece.color, t] } else if piece.colors.count > 1 { piece.colors[0] = t } else { piece.colors = [t] } } }
}

/// The piece as it will hang, large and live.
struct Stage: View {
    let piece: Piece
    /// Pictures that aren't kept yet.
    var fresh: [UUID: Data] = [:]
    var height: CGFloat = 270
    var body: some View {
        let s = HungPiece.size(piece)
        GeometryReader { g in
            let scale = min((height - 30) / s.height, (g.size.width - 40) / s.width, 4)
            ZStack(alignment: .top) {
                if piece.type.group.hangs { Rod().padding(.leading, -10).padding(.trailing, -200).offset(y: 16 + 3.5 * scale - Rod.height / 2) }
                if piece.showsPhoto, let id = piece.photo?.shown, let d = fresh[id], let i = UIImage(data: d) { Image(uiImage: i).resizable().scaledToFit().padding(20).frame(height: height) }
                else { HungPiece(piece: piece, scale: scale).padding(.top, piece.type.group.hangs ? 16 : (height - s.height * scale) / 2) }
            }
            .frame(width: g.size.width, height: height, alignment: .top)
        }
        .frame(height: height).background(.field).accessibilityElement(children: .ignore).accessibilityLabel(piece.title).accessibilityAddTraits([.isImage, .updatesFrequently])
    }
}

/// Fills a closet piece by piece: choose, look, hang it up, and go on with the next one.
struct AddScreen: View {
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    @Environment(\.verticalSizeClass) private var tall
    @State private var piece = Piece(.tshirt)
    @State private var hung: [UUID] = []
    @State private var lift = false
    @State private var room: CGFloat = 700

    var body: some View {
        NavigationStack {
            let layout = tall == .compact ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
            layout {
                Stage(piece: piece, height: tall == .compact ? 240 : min(max(room * 0.36, 150), 250)).offset(y: lift ? -40 : 0).opacity(lift ? 0 : 1).background(.field)
                    .overlay(alignment: .bottomLeading) { if !hung.isEmpty { done } }
                ScrollView { Designer(piece: $piece, round: hung.count).column(1060).padding(.vertical, 18) }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { room = $0 }
            .page().navigationTitle(hung.isEmpty ? "a new piece" : "\(Say.count(hung.count, "piece")) hung up").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { if hung.isEmpty { Button("cancel", systemImage: "xmark") { dismiss() } } else { Button("done") { dismiss() } } }
                ToolbarItem(placement: .primaryAction) { Button("photos", systemImage: "camera") { navigator.cover = .photos } }
            }
            .safeAreaInset(edge: .bottom) { Button("hang it up", action: hang).buttonStyle(BigButton()).column(1060).padding(.vertical, 10).background(.paper) }
        }
        .tint(.ink).interactiveDismissDisabled(false).sensoryFeedback(.impact(weight: .light), trigger: hung.count)
    }

    /// What was hung up just now. A touch opens it for more.
    private var done: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) { ForEach(hung.reversed(), id: \.self) { id in if let p = library.closet.piece(id) { FittedPiece(piece: p).padding(4).frame(width: 40, height: 40).background(.deep, in: .rect(cornerRadius: 10)).transition(.scale) } } }.padding(10)
        }
        .scrollIndicators(.hidden).accessibilityHidden(true)
    }

    private func hang() {
        var p = piece; p.created = .now
        library.save([p]); withAnimation(.snappy) { hung.append(p.id) }
        withAnimation(.easeIn(duration: 0.16)) { lift = true } completion: {
            // The next one starts like this one: people often have several of a kind.
            piece = Piece(piece.type, colors: piece.colors, cut: piece.cut, pattern: piece.pattern); withAnimation(.snappy) { lift = false }
        }
    }
}

/// All about a piece. Everything but its kind may stay empty.
struct PieceEditor: View {
    @State var piece: Piece
    @State private var fresh: [UUID: Data] = [:]
    @State private var isWorking = false
    @State private var showsCare = false
    @State private var hasDate = false
    @State private var isLeaving = false
    @State private var start: Piece?
    @State private var trouble = false
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    Stage(piece: piece, fresh: fresh).padding(.horizontal, -Theme.edge)
                    look
                    if !piece.showsPhoto { Designer(piece: $piece) } else { photoKind }
                    details
                    washing
                    DisclosureGroup(isExpanded: $showsCare) { CareEditor(care: $piece.care).padding(.top, 14) } label: { HStack { Text("care label").font(.serif(.title3)); Spacer(); if !showsCare { ForEach(piece.care.signs.prefix(4), id: \.self) { CareSign(sign: $0, size: 24) } } } }.tint(.quiet)
                    VStack(alignment: .leading, spacing: 8) { Text("notes").font(.serif(.title3)); TextField("anything to remember", text: Binding(get: { piece.notes ?? "" }, set: { piece.notes = $0.isEmpty ? nil : $0 }), axis: .vertical).lineLimit(2...8).padding(14).background(.block, in: .rect(cornerRadius: 16)) }
                }
                .column(1060).padding(.bottom, 30)
            }
            .scrollDismissesKeyboard(.interactively).page().navigationTitle(library.closet.piece(piece.id) == nil ? "a new piece" : "change").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("cancel", systemImage: "xmark") { if piece == start { dismiss() } else { isLeaving = true } } }
                ToolbarItem(placement: .confirmationAction) { Button("save", action: save).disabled(isWorking) }
            }
            .confirmationDialog("leave without saving?", isPresented: $isLeaving, titleVisibility: .visible) { Button("don't save", role: .destructive) { dismiss() }; Button("save", action: save) }
        }
        .tint(.ink).interactiveDismissDisabled(piece != start).onAppear { if start == nil { start = piece; hasDate = piece.bought != nil } }
    }
    private func save() {
        for k in [\Piece.name, \.brand, \.size, \.material, \.place, \.notes] { let t = piece[keyPath: k]?.trimmingCharacters(in: .whitespacesAndNewlines); piece[keyPath: k] = (t ?? "").isEmpty ? nil : t }
        let isNew = library.closet.piece(piece.id) == nil, mine = piece, pictures = fresh.filter { mine.pictures.contains($0.key) }
        // What happened to it meanwhile, such as going into the basket, stays.
        library.change(isNew ? "hung up" : "saved", pictures: pictures) { c in var p = mine; if let now = c.piece(p.id) { p.basket = now.basket; p.lent = now.lent; p.gone = now.gone; p.isFavorite = now.isFavorite }; return .init(changed: [p]) }
        dismiss()
    }

    private var look: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let photo = piece.photo {
                Picker("look", selection: $piece.showsPhoto.animation()) { Text("photo").tag(true); Text("drawing").tag(false) }.pickerStyle(.segmented)
                FlowRow {
                    if photo.hasBoth, piece.showsPhoto { Button(photo.usesCutout ? "show the whole photo" : "only the piece") { withAnimation { piece.photo?.usesCutout.toggle() } }.buttonStyle(ChipButton()) }
                    PhotoButtons(label: "another photo", limit: 1, isWorking: $isWorking, take: take)
                    Button("remove the photo") { withAnimation { piece.photo = nil; piece.showsPhoto = false } }.buttonStyle(ChipButton())
                }
            } else { FlowRow { PhotoButtons(label: "photo", limit: 1, isWorking: $isWorking, take: take) } }
            if trouble { Text("that picture couldn't be read.").foregroundStyle(.alert) }
        }
    }
    private func take(_ all: [Data]) async {
        trouble = false; guard let d = all.first, let s = await PhotoWork.look(d) else { trouble = true; return }
        withAnimation { fresh.merge(s.pictures) { $1 }; piece.photo = s.photo; piece.showsPhoto = true }
    }

    private var photoKind: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("what it is").font(.subheadline).foregroundStyle(.quiet)
            HStack { KindMenu(kind: Binding(get: { piece.type }, set: { piece.become($0) })); Spacer(); ForEach(Array(piece.colors.prefix(2).enumerated()), id: \.offset) { i, t in ColorPicker(i == 0 ? "main color" : "second color", selection: Binding(get: { Color(t) }, set: { piece.colors[i] = Tint($0) }), supportsOpacity: false).labelsHidden() }; Text(piece.color.name).foregroundStyle(.quiet) }
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("details").font(.serif(.title3)).padding(.bottom, 4)
            LineField(name: "name", text: $piece.name, hint: Piece(piece.type, colors: piece.colors).title)
            LineField(name: "brand", text: $piece.brand, known: library.known(\.brand))
            LineField(name: "size", text: $piece.size, known: library.known(\.size))
            LineField(name: "material", text: $piece.material, known: library.known(\.material))
            LineField(name: "kept in", text: $piece.place, hint: "a drawer, a box, the attic", known: library.known(\.place))
            NumberField(name: "price", value: $piece.price, unit: library.currency.lowercased())
            HStack { Text("bought").foregroundStyle(.quiet); Spacer()
                if hasDate { DatePicker("bought", selection: Binding(get: { (piece.bought ?? .today).date }, set: { piece.bought = Day($0) }), in: ...Date.now, displayedComponents: .date).labelsHidden().tint(.walnut); Button("not known", systemImage: "xmark") { hasDate = false; piece.bought = nil }.labelStyle(.iconOnly).frame(width: 44, height: 44) }
                else { Button("add a day") { hasDate = true; piece.bought = .today }.frame(minHeight: 44) } }.frame(minHeight: 50).overlay(alignment: .bottom) { Hair() }
            VStack(alignment: .leading, spacing: 8) {
                Text("seasons").font(.subheadline).foregroundStyle(.quiet)
                FlowRow { ForEach(Season.allCases, id: \.self) { s in let on = piece.seasons.contains(s); Button(s.rawValue) { withAnimation(.snappy) { piece.seasons = Season.allCases.filter { ($0 == s) != piece.seasons.contains($0) } } }.buttonStyle(ChipButton(isOn: on)).accessibilityAddTraits(on ? .isSelected : []) } }
            }.padding(.top, 18)
        }
    }

    private var washing: some View {
        let usual = library.closet.setup.wears(for: piece.type)
        return VStack(alignment: .leading, spacing: 12) {
            Text("wearing and washing").font(.serif(.title3))
            Stepper { HStack { Text("how many of these").foregroundStyle(.quiet); Spacer(); Text("\(piece.copies)").monospacedDigit() } } onIncrement: { piece.count = piece.copies + 1 } onDecrement: { piece.count = piece.copies > 2 ? piece.copies - 1 : nil }
            WearsStepper(name: "wash after", value: Binding(get: { piece.washAfter ?? usual ?? 0 }, set: { piece.washAfter = $0 == usual ?? 0 ? nil : $0 }))
            if piece.washAfter != nil { Button("back to usual for \(piece.type.plural)") { piece.washAfter = nil }.buttonStyle(ChipButton()) }
            Stepper { HStack { Text("worn before, about").foregroundStyle(.quiet); Spacer(); Text("\(piece.wornBefore ?? 0)").monospacedDigit() } } onIncrement: { let n = piece.wornBefore ?? 0; piece.wornBefore = n + (n < 10 ? 1 : 10) } onDecrement: { let n = piece.wornBefore ?? 0; piece.wornBefore = n > 10 ? n - 10 : n > 1 ? n - 1 : nil }
        }
    }
}

/// 0 is never.
struct WearsStepper: View {
    let name: String
    @Binding var value: Int
    var body: some View {
        Stepper { HStack { Text(name).foregroundStyle(.quiet); Spacer(); Text(value == 0 ? "never" : Say.count(value, "wear")).monospacedDigit() } } onIncrement: { value = min(value + 1, 99) } onDecrement: { value = max(value - 1, 0) }
            .accessibilityValue(value == 0 ? "never" : Say.count(value, "wear"))
    }
}

struct KindMenu: View {
    @Binding var kind: Kind
    /// Whether anybody or anything has said what it is.
    var isKnown = true
    var body: some View {
        Menu { ForEach(Shelf.allCases, id: \.self) { s in Menu(s.name) { ForEach(Kind.allCases.filter { $0.group == s }) { k in Button(k.name) { kind = k } } } } } label: { Label(isKnown ? kind.name : "what is it?", systemImage: "chevron.up.chevron.down") }.buttonStyle(ChipButton(isOn: !isKnown)).menuOrder(.fixed)
    }
}
