import Model
import Rows
import SwiftUI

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

/// Fills a closet piece by piece: choose something to start from, change what's different, hang it up, and go on.
struct AddScreen: View {
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    @State private var bench: Workbench?
    @State private var hung: [UUID] = []

    var body: some View {
        NavigationStack {
            Starts(hung: hung) { d in bench = Workbench(d) }
                .navigationTitle(hung.isEmpty ? "a new piece" : "\(Say.count(hung.count, "piece")) hung up").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { if hung.isEmpty { Button("cancel", systemImage: "xmark") { dismiss() } } else { Button("done") { dismiss() } } }
                    ToolbarItem(placement: .primaryAction) { Button("photos", systemImage: "camera") { navigator.cover = .photos } }
                }
                .navigationDestination(item: $bench) { b in NewPiece(bench: b) { hang(b) } leave: { bench = nil } }
        }
        .frame(maxWidth: Rehearsals.room?.width ?? .infinity, maxHeight: Rehearsals.room?.height ?? .infinity)
        .tint(.ink).sensoryFeedback(.impact(weight: .light), trigger: hung.count)
        .onAppear { if let f = Rehearsals.value("-form").flatMap(Form.named) { var d = f.design; if let r = Rehearsals.value("-recipe") { _ = d.read(r.replacingOccurrences(of: ";", with: " ")) }; let b = Workbench(d); if let a = Rehearsals.value("-area") { b.area = a }; if let s = Rehearsals.value("-side").flatMap(Workbench.Side.init) { b.side = s }; if let p = Rehearsals.value("-part").flatMap(Part.init) { b.touch(p) }; bench = b } }
    }
    private func hang(_ b: Workbench) {
        let p = Piece(b.design); library.save([p]); withAnimation(.snappy) { hung.append(p.id) }; bench = nil
    }
}

/// The editor for something that is in the closet already.
private struct ChangedPiece: View {
    let bench: Workbench
    let keep: (Design) -> Void
    var body: some View { Editor(bench: bench, changesKind: true).navigationTitle(bench.design.name).navigationBarTitleDisplayMode(.inline).onChange(of: bench.design) { keep(bench.design) } }
}

/// The editor while something new is made.
private struct NewPiece: View {
    let bench: Workbench
    let hang: () -> Void, leave: () -> Void
    @State private var isLeaving = false
    @Environment(\.verticalSizeClass) private var tall
    var body: some View {
        Editor(bench: bench).navigationTitle(bench.design.name).navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom, spacing: 0) { if !bench.types, tall != .compact { Button("hang it up", action: hang).buttonStyle(BigButton()).column(1060).padding(.vertical, 8).background(.paper) } }
            .navigationBarBackButtonHidden(bench.isTouched).toolbar { if bench.isTouched { ToolbarItem(placement: .topBarLeading) { Button("back", systemImage: "chevron.backward") { isLeaving = true } } }; if tall == .compact { ToolbarItem(placement: .confirmationAction) { Button("hang it up", action: hang) } } }
            .confirmationDialog("leave it without hanging it up?", isPresented: $isLeaving, titleVisibility: .visible) { Button("don't keep it", role: .destructive, action: leave); Button("hang it up", action: hang) }
            .interactiveDismissDisabled(bench.isTouched)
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
    @State private var bench: Workbench?
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    Stage(piece: piece, fresh: fresh).padding(.horizontal, -Theme.edge)
                    look
                    if piece.showsPhoto { photoKind }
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
            .navigationDestination(item: $bench) { b in
                // What is changed there is kept at once in here, and in the closet with everything else.
                ChangedPiece(bench: b) { piece.draw($0) }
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
            if !piece.showsPhoto { Button { bench = Workbench(Design(from: piece)) } label: { Label("change the drawing", systemImage: "pencil.and.scribble") }.buttonStyle(BigButton(isQuiet: true)) }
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
