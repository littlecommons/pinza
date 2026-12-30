import SwiftUI

// The building blocks of every page.

/// A section on a page: a serif heading and what belongs to it.
struct Block<Content: View, Trailing: View>: View {
    let title: String
    let content: Content
    let trailing: Trailing
    init(_ title: String, @ViewBuilder content: () -> Content, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) { self.title = title; self.content = content(); self.trailing = trailing() }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) { Text(title).font(.serif(.title3)).accessibilityAddTraits(.isHeader); Spacer(minLength: 8); trailing }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The one important button of a screen.
struct BigButton: ButtonStyle {
    var isQuiet = false
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.serif(.title3)).multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 56).padding(.horizontal, 16).padding(.vertical, 4)
            .foregroundStyle(isQuiet ? Theme.ink : Theme.onAccent).background(isQuiet ? Theme.block : Theme.accent, in: .rect(cornerRadius: 18))
            .opacity(isEnabled ? 1 : 0.4).scaleEffect(configuration.isPressed ? 0.98 : 1).animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

/// For choices and secondary actions.
struct ChipButton: ButtonStyle {
    var isOn = false
    /// What it's filled with when it isn't chosen.
    var rest = Theme.block
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.subheadline.weight(.medium)).multilineTextAlignment(.leading)
            .padding(.horizontal, 14).padding(.vertical, 8).frame(minHeight: 44)
            .foregroundStyle(isOn ? Theme.onAccent : Theme.ink).background(isOn ? Theme.accent : rest, in: .rect(cornerRadius: 14))
            .opacity(configuration.isPressed ? 0.7 : isEnabled ? 1 : 0.4).contentShape(.rect)
    }
}

/// Puts its content in rows and starts a new one when it's full.
nonisolated struct FlowRow: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { place(subviews, width: proposal.width ?? .infinity).size }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (s, p) in zip(subviews, place(subviews, width: b.width).points) { s.place(at: CGPoint(x: b.minX + p.x, y: b.minY + p.y), proposal: ProposedViewSize(width: b.width, height: nil)) }
    }
    private func place(_ subviews: Subviews, width: CGFloat) -> (points: [CGPoint], size: CGSize) {
        var x = 0.0, y = 0.0, row = 0.0, widest = 0.0, out: [CGPoint] = []
        for s in subviews {
            let z = s.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if x > 0, x + z.width > width { x = 0; y += row + spacing; row = 0 }
            out.append(CGPoint(x: x, y: y)); x += z.width + spacing; row = max(row, z.height); widest = max(widest, x - spacing)
        }
        return (out, CGSize(width: width.isFinite ? min(widest, width) : widest, height: y + row))
    }
}

/// One of a few, all in sight. Touching the chosen one again takes it away when nothing is a fine answer.
struct ChipChoice<T: Hashable>: View {
    let name: String
    @Binding var selection: T?
    let options: [(T, String)]
    var isOptional = true
    var rest = Theme.block
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(name).font(.subheadline).foregroundStyle(.quiet).accessibilityHidden(true)
            FlowRow { ForEach(options, id: \.0) { o in let on = selection == o.0
                Button(o.1) { withAnimation(.snappy) { selection = on && isOptional ? nil : o.0 } }.buttonStyle(ChipButton(isOn: on, rest: rest)).accessibilityAddTraits(on ? .isSelected : []) } }
        }
        .accessibilityElement(children: .contain).accessibilityLabel(name)
    }
}

struct EmptyState: View {
    let title: String, text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) { Text(title).font(.serif(.title2)); Text(text).foregroundStyle(Theme.ink.opacity(0.78)) }
            .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 20).accessibilityElement(children: .combine)
    }
}

/// A line of a list with a name, a value and somewhere to go.
struct LinkLabel: View {
    let name: String
    var value = ""
    var body: some View {
        HStack { Text(name); Spacer(minLength: 12); Text(value).foregroundStyle(.quiet).multilineTextAlignment(.trailing); Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(.quiet).accessibilityHidden(true) }
            .frame(minHeight: 52).contentShape(.rect).overlay(alignment: .bottom) { Hair() }
    }
}
struct Hair: View { var color = Theme.line; var body: some View { Rectangle().fill(color).frame(height: 1).accessibilityHidden(true) } }

/// Text that is written right where it's shown.
struct LineField: View {
    let name: String
    @Binding var text: String?
    var hint = ""
    var known: [String] = []
    @FocusState private var isTyping: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 14) {
                Text(name).foregroundStyle(.quiet).accessibilityHidden(true)
                TextField(hint, text: Binding(get: { text ?? "" }, set: { text = $0.isEmpty ? nil : $0 })).multilineTextAlignment(.trailing).focused($isTyping).submitLabel(.done).accessibilityLabel(name).autocorrectionDisabled()
            }
            .frame(minHeight: 50).contentShape(.rect).onTapGesture { isTyping = true }
            // What was written on other pieces, so that nobody types a brand twice.
            let fits = known.filter { $0 != text && (text ?? "").isEmpty || $0.lowercased().hasPrefix((text ?? "").lowercased()) && $0 != text }.prefix(6)
            if isTyping, !fits.isEmpty { ScrollView(.horizontal) { HStack { ForEach(Array(fits), id: \.self) { k in Button(k) { text = k; isTyping = false }.buttonStyle(ChipButton()) } } }.scrollIndicators(.hidden).padding(.bottom, 8) }
        }
        .overlay(alignment: .bottom) { Rectangle().fill(isTyping ? Theme.accent : Theme.line).frame(height: isTyping ? 2 : 1) }
    }
}

/// A number that may be unknown.
struct NumberField: View {
    let name: String
    @Binding var value: Double?
    var unit = ""
    @State private var text = ""
    @FocusState private var isTyping: Bool
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(name).foregroundStyle(.quiet).accessibilityHidden(true); Spacer(minLength: 8)
            TextField("", text: $text).keyboardType(.decimalPad).multilineTextAlignment(.trailing).focused($isTyping).accessibilityLabel(name).frame(maxWidth: 140)
            if !unit.isEmpty { Text(unit).foregroundStyle(.quiet) }
        }
        .frame(minHeight: 50).contentShape(.rect).onTapGesture { isTyping = true }
        .overlay(alignment: .bottom) { Rectangle().fill(isTyping ? Theme.accent : Theme.line).frame(height: isTyping ? 2 : 1) }
        .onAppear { text = value.map { Say.number($0) } ?? "" }
        .onChange(of: text) { if isTyping { value = Self.read(text) } }
    }
    /// Takes a comma or a point, whatever the phone is set to.
    static func read(_ s: String) -> Double? { Double(s.replacingOccurrences(of: ",", with: ".").filter { $0.isNumber || $0 == "." }).flatMap { $0 >= 0 && $0 < 1e9 ? $0 : nil } }
}

/// Says what just happened, with a way back.
struct NoticeBar: View {
    @Environment(Library.self) private var library
    @Environment(\.accessibilityVoiceOverEnabled) private var hasVoice
    var body: some View {
        if let n = library.notice {
            HStack(spacing: 14) {
                Text(n.text).font(.subheadline).lineLimit(3); Spacer(minLength: 0)
                if !n.undo.isEmpty { Button("undo") { library.undoLast() }.font(.subheadline.weight(.bold)).frame(minWidth: 44, minHeight: 44).contentShape(.rect) }
            }
            .buttonStyle(.plain).padding(.leading, 18).padding(.trailing, 14).padding(.vertical, 5).frame(minHeight: 54).foregroundStyle(.paper).background(.ink, in: .rect(cornerRadius: 18))
            .padding(.horizontal, 16).padding(.bottom, 8).frame(maxWidth: 520).transition(.move(edge: .bottom).combined(with: .opacity))
            .task(id: n.id) {
                AccessibilityNotification.Announcement(n.text).post(); try? await Task.sleep(for: .seconds(hasVoice ? 20 : 8))
                if !Task.isCancelled, library.notice?.id == n.id { withAnimation { library.notice = nil } }
            }
        }
    }
}

extension View {
    /// A page of the app: paper behind it, one column that doesn't get too wide.
    func page(_ paper: Color = Theme.paper) -> some View { foregroundStyle(.ink).scrollContentBackground(.hidden).background { paper.ignoresSafeArea(.all) } }
    func column(_ width: CGFloat = 680) -> some View { padding(.horizontal, Theme.edge).frame(maxWidth: width, alignment: .leading).frame(maxWidth: .infinity, alignment: .leading) }
}
