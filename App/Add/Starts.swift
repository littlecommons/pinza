import Drawings
import Model
import SwiftUI

/// Everything there is to start from: all kinds of things, already drawn, and what is in the closet.
struct Starts: View {
    var hung: [UUID] = []
    /// Only what somebody may change this into.
    let choose: (Design) -> Void
    @Environment(Library.self) private var library
    @State private var text = ""
    @State private var searches = false
    @State private var shelf: Shelf? = .tops
    @ScaledMetric(relativeTo: .caption) private var tile = 98.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if !hung.isEmpty {
                    ScrollView(.horizontal) { HStack(spacing: 8) { ForEach(hung.reversed(), id: \.self) { id in if let p = library.closet.piece(id), let d = p.design { Button { choose(d) } label: { FittedPiece(piece: p).padding(6).frame(width: 60, height: 60).background(.field, in: .rect(cornerRadius: 14)) }.buttonStyle(.plain).accessibilityLabel("another \(p.title)") } } }.padding(.horizontal, Theme.edge) }.scrollIndicators(.hidden).padding(.horizontal, -Theme.edge)
                }
                if text.isEmpty {
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(Shelf.allCases, id: \.self) { s in chip(s.name, s) }
                            if library.closet.present.contains(where: { !$0.showsPhoto }) { chip("like one i have", nil) }
                        }.padding(.horizontal, Theme.edge)
                    }.scrollIndicators(.hidden).padding(.horizontal, -Theme.edge)
                }
                let own = library.closet.present.filter { !$0.showsPhoto }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: min(tile, 160), maximum: 190), spacing: 10)], spacing: 10) {
                    if !text.isEmpty { ForEach(Form.find(text)) { f in cell(f.name, Piece(f.design)) { choose(f.design) } } }
                    else if let shelf { ForEach(Form.of(shelf)) { f in cell(f.name, Piece(f.design)) { choose(f.design) } } }
                    else { ForEach(own) { p in cell(p.title, p) { choose(Design(from: p)) } } }
                }
                if !text.isEmpty, Form.find(text).isEmpty { EmptyState(title: "nothing is called that", text: "choose something near it. every part of it can be changed.") }
            }
            .column(1060).padding(.vertical, 12)
        }
        .scrollDismissesKeyboard(.immediately).page().searchable(text: $text, isPresented: $searches, placement: .navigationBarDrawer(displayMode: .always), prompt: "kimono, hoodie, boots")
        .onChange(of: hung.count) { text = ""; searches = false }
    }
    private func chip(_ name: String, _ s: Shelf?) -> some View { Button(name) { withAnimation(.snappy) { shelf = s } }.buttonStyle(ChipButton(isOn: shelf == s)).accessibilityAddTraits(shelf == s ? .isSelected : []) }
    /// Tops and jackets are drawn at one scale, or an oversized t-shirt would look smaller than a normal one.
    private func limit(_ p: Piece) -> CGFloat { switch p.type.group { case .tops, .layers: 1.04; case .bottoms: 1.2; default: .infinity } }
    private func cell(_ name: String, _ p: Piece, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            VStack(spacing: 8) { FittedPiece(piece: p, limit: limit(p)).frame(height: 88).padding(.horizontal, 6); Text(name).font(.caption).lineLimit(2, reservesSpace: true).multilineTextAlignment(.center).minimumScaleFactor(0.85) }
                .padding(.vertical, 10).padding(.horizontal, 6).frame(maxWidth: .infinity).background(.field, in: .rect(cornerRadius: 18)).contentShape(.rect)
        }.buttonStyle(.plain).accessibilityLabel(name)
    }
}
