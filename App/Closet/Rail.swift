import Model
import SwiftUI

/// The wooden rod that hooks hang on.
struct Rod: View {
    static let height: CGFloat = 7
    var body: some View {
        Capsule().fill(.wood).overlay(alignment: .top) { Capsule().fill(.white.opacity(0.22)).frame(height: 1.5).padding(.horizontal, 6).padding(.top, 1.2) }
            .frame(height: Self.height).shadow(color: .black.opacity(0.18), radius: 2, y: 2).accessibilityHidden(true)
    }
}
struct Plank: View {
    var body: some View { VStack(spacing: 0) { Rectangle().fill(.wood).frame(height: 7); Rectangle().fill(Theme.woodDark).frame(height: 3) }.clipShape(.rect(cornerRadius: 1.5)).shadow(color: .black.opacity(0.16), radius: 3, y: 3).accessibilityHidden(true) }
}

/// How pieces are placed beside each other: hanging ones overlap a little, like in a real closet.
enum Spacing {
    static func overlap(_ s: Shelf) -> CGFloat { switch s { case .tops, .layers: -22; case .whole: -12; case .bottoms: 4; default: 7 } }
    static func width(_ p: Piece, _ scale: CGFloat) -> CGFloat { max(HungPiece.size(p).width * scale, 44) }
    static func height(_ p: [Piece], _ scale: (Piece) -> CGFloat) -> CGFloat { p.map { HungPiece.size($0).height * scale($0) }.max() ?? 0 }
}

/// What a rail does with its pieces.
struct RailAction {
    var tap: (Piece) -> Void
    /// Marked with a clothespin.
    var isChosen: (Piece) -> Bool = { _ in false }
    /// A hanger with only its shadow.
    var isAway: (Piece) -> Bool = { _ in false }
    var hint = ""
    var hasMenu = true
}

/// One rail or shelf that goes on to the side.
struct Rail: View {
    let shelf: Shelf
    let pieces: [Piece]
    var size: CGFloat = 1
    let action: RailAction
    @Environment(\.horizontalSizeClass) private var wide
    var body: some View {
        let scale = Measure.scale(shelf) * size * (wide == .regular ? 1.25 : 1), tall = Spacing.height(pieces) { _ in scale }
        ScrollView(.horizontal) {
            LazyHStack(alignment: shelf.hangs ? .top : .bottom, spacing: shelf.hangs ? Spacing.overlap(shelf) * scale : 16) {
                ForEach(pieces) { RailPiece(piece: $0, scale: scale, action: action) }
            }
            .padding(.horizontal, Theme.edge).frame(height: tall + (shelf.hangs ? 6 : 0), alignment: shelf.hangs ? .top : .bottom)
        }
        .scrollIndicators(.hidden).scrollClipDisabled()
        .background(alignment: .top) { if shelf.hangs { Rod().padding(.leading, -10).padding(.trailing, -200).offset(y: 3.5 * scale - Rod.height / 2) } }
        .padding(.bottom, shelf.hangs ? 4 : 10).background(alignment: .bottom) { if !shelf.hangs { Plank().padding(.horizontal, -4) } }
    }
}

/// As many rails as it takes to show everything at once.
struct Rails: View {
    let pieces: [Piece]
    let action: RailAction
    @Environment(\.horizontalSizeClass) private var wide
    @State private var width: CGFloat = 0
    private struct Row: Identifiable { let id: UUID; let hangs: Bool; let pieces: [Piece] }

    private func rows(_ scale: (Piece) -> CGFloat) -> [Row] {
        var out: [Row] = []
        for hangs in [true, false] {
            var row: [Piece] = [], x: CGFloat = 0
            for p in pieces where p.type.group.hangs == hangs {
                let w = Spacing.width(p, scale(p)) + (hangs ? Spacing.overlap(p.type.group) * scale(p) : 16)
                if !row.isEmpty, x + w > width - Theme.edge * 2 + 16 { out.append(Row(id: row[0].id, hangs: hangs, pieces: row)); row = []; x = 0 }
                row.append(p); x += w
            }
            if !row.isEmpty { out.append(Row(id: row[0].id, hangs: hangs, pieces: row)) }
        }
        return out
    }
    var body: some View {
        // One size for everything that hangs, so that a coat is longer than a shirt here too.
        let k: CGFloat = wide == .regular ? 1.25 : 1
        let scale: (Piece) -> CGFloat = { p in p.type.group.hangs ? 1.3 * k : Measure.scale(p.type.group) * k }
        LazyVStack(alignment: .leading, spacing: 26) {
            ForEach(width > 0 ? rows(scale) : []) { row in
                HStack(alignment: row.hangs ? .top : .bottom, spacing: 0) {
                    ForEach(row.pieces) { p in RailPiece(piece: p, scale: scale(p), action: action).padding(.trailing, row.hangs ? Spacing.overlap(p.type.group) * scale(p) : 16) }
                }
                .padding(.horizontal, Theme.edge).frame(maxWidth: .infinity, alignment: .leading)
                .background(alignment: .top) { if row.hangs { Rod().padding(.leading, -10).padding(.trailing, -200).offset(y: 3.5 * 1.3 * k - Rod.height / 2) } }
                .padding(.bottom, row.hangs ? 0 : 10).background(alignment: .bottom) { if !row.hangs { Plank().padding(.horizontal, -4) } }
            }
        }
        .frame(maxWidth: .infinity).onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}

struct RailPiece: View {
    let piece: Piece, scale: CGFloat, action: RailAction
    @Environment(Library.self) private var library
    var body: some View {
        let away = action.isAway(piece), chosen = action.isChosen(piece), state = library.closet.state(piece)
        Button { action.tap(piece) } label: {
            HungPiece(piece: piece, scale: scale, isAway: away)
                .overlay(alignment: .top) { if chosen { Clothespin().offset(y: piece.type.group.hangs ? HungPiece.top(piece) * scale - 12 : -14).transition(.move(edge: .top).combined(with: .opacity)) } }
                .overlay(alignment: .top) { if !away, !chosen, state.isDirty { DropTag(isFull: state == .basket).offset(x: 11, y: piece.type.group.hangs ? 1 : -16) } }
                .frame(minWidth: 44, minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.plain).zIndex(away ? -1 : 0)
        .modifier(PieceMenu(piece: piece, isOn: action.hasMenu))
        .accessibilityLabel(piece.title).accessibilityValue([chosen ? "chosen" : nil, Say.state(state)].compactMap { $0 }.joined(separator: ", ")).accessibilityHint(action.hint).accessibilityAddTraits(chosen ? .isSelected : [])
    }
}

/// The app's own mark for "this one".
struct Clothespin: View {
    var height: CGFloat = 26
    var body: some View {
        let w = height * 0.34
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: w * 0.3).fill(Color(red: 0.89, green: 0.73, blue: 0.5))
            RoundedRectangle(cornerRadius: w * 0.3).stroke(Theme.woodDark, lineWidth: 1)
            Rectangle().fill(Theme.woodDark).frame(width: 0.9, height: height * 0.86).padding(.top, height * 0.07)
            Capsule().fill(Color(white: 0.55)).frame(width: w * 1.3, height: height * 0.14).padding(.top, height * 0.34)
        }
        .frame(width: w, height: height).shadow(color: .black.opacity(0.25), radius: 1.5, y: 1).accessibilityHidden(true)
    }
}

/// A small drop on the hook of what needs a wash. It's filled when the piece is in the basket.
struct DropTag: View {
    var isFull = false
    var body: some View {
        Image(systemName: isFull ? "drop.fill" : "drop").font(.system(size: 10, weight: .bold)).foregroundStyle(.onWalnut).frame(width: 19, height: 19).background(.walnut, in: .circle).accessibilityHidden(true)
    }
}

/// What can be done with a piece from wherever it hangs.
struct PieceMenu: ViewModifier {
    let piece: Piece
    var isOn = true
    @Environment(Library.self) private var library
    @Environment(Navigator.self) private var navigator
    func body(content: Content) -> some View { if isOn { content.contextMenu { items } } else { content } }
    @ViewBuilder private var items: some View {
        let state = library.closet.state(piece), worn = library.closet.log(navigator.today)?.pieces.contains(piece.id) ?? false
        Button("open", systemImage: "arrow.up.forward.square") { navigator.open(.piece(piece.id)) }
        Button(worn ? "not worn today" : "worn today", systemImage: worn ? "minus.circle" : "checkmark.circle") { library.toggleWorn(piece, on: navigator.today) }
        if state == .washing { Button("back in the closet", systemImage: "hanger") { library.change("back in the closet") { $0.back([piece.id]) } } }
        else if state == .basket { Button("out of the basket", systemImage: "arrow.uturn.backward") { library.change("out of the basket") { $0.outOfBasket([piece.id]) } } }
        else { Button("into the basket", systemImage: "basket") { library.change("in the basket") { $0.toBasket([piece.id]) } } }
        Button(piece.isFavorite ? "not a favorite" : "favorite", systemImage: piece.isFavorite ? "heart.slash" : "heart") { var p = piece; p.isFavorite.toggle(); library.save([p]) }
        Button("change", systemImage: "pencil") { navigator.cover = .edit(piece) }
    }
}

/// Chooses pieces from the whole closet.
struct PiecePicker: View {
    let title: String, done: String
    var chosen: [UUID] = []
    var allowsNone = false
    let choices: [Piece]
    let finish: ([UUID]) -> Void
    @State private var picked: [UUID] = []
    @State private var finder = Finder()
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            let ids = Set(choices.map(\.id)), action = RailAction(tap: { p in withAnimation(.snappy) { if let i = picked.firstIndex(of: p.id) { picked.remove(at: i) } else { picked.append(p.id) } } }, isChosen: { picked.contains($0.id) }, hint: "chooses it", hasMenu: false)
            ScrollView {
                if choices.isEmpty { EmptyState(title: "nothing to choose", text: "there's nothing here for this right now.").column() }
                if finder.isActive { Rails(pieces: finder.find(in: library.closet).filter { ids.contains($0.id) }, action: action).padding(.vertical, 20) } else {
                    LazyVStack(alignment: .leading, spacing: 26) {
                        ForEach(Shelf.allCases, id: \.self) { s in
                            let here = library.closet.shelf(s).filter { ids.contains($0.id) }
                            if !here.isEmpty { VStack(alignment: .leading, spacing: 12) { Text(s.name).font(.serif(.title3)).padding(.horizontal, Theme.edge).accessibilityAddTraits(.isHeader); Rail(shelf: s, pieces: here, size: 0.85, action: action) } }
                        }
                    }
                    .padding(.vertical, 20)
                }
            }
            .page(Theme.field).searchable(text: $finder.text, placement: .navigationBarDrawer(displayMode: .always), prompt: "find a piece")
            .navigationTitle(title).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("cancel", systemImage: "xmark") { dismiss() } } }
            .safeAreaInset(edge: .bottom) { Button(picked.isEmpty ? done : "\(done) (\(picked.count))") { finish(picked); dismiss() }.buttonStyle(BigButton()).disabled(picked.isEmpty && !allowsNone).column(1060).padding(.vertical, 10) }
        }
        .tint(.ink).onAppear { if picked.isEmpty { picked = chosen } }
    }
}
