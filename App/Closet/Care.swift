import Model
import Rows
import SwiftUI

/// Care signs, drawn for this app in the same line as the clothes. Their words always stand beside them.
struct CareSign: View {
    enum Sign: Hashable { case wash(Care.Wash), dry(Care.Dry), iron(Care.Iron), bleach(Care.Bleach), clean(Care.Clean)
        var name: String { switch self { case .wash(let x): x.name; case .dry(let x): x.name; case .iron(let x): x.name; case .bleach(let x): x.name; case .clean(let x): x.name } } }
    let sign: Sign
    var size: CGFloat = 34
    var body: some View {
        Canvas { c, s in
            let k = s.width / 34; c.scaleBy(x: k, y: k)
            let line = StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round), ink = GraphicsContext.Shading.color(Theme.ink)
            func draw(_ build: (inout Path) -> Void) { var p = Path(); build(&p); c.stroke(p, with: ink, style: line) }
            func dots(_ n: Int, _ y: CGFloat) { for i in 0..<n { let x = 17 + (CGFloat(i) - CGFloat(n - 1) / 2) * 5; c.fill(Path(ellipseIn: CGRect(x: x - 1.5, y: y - 1.5, width: 3, height: 3)), with: ink) } }
            func no() { draw { $0.move(to: .init(x: 6, y: 5)); $0.addLine(to: .init(x: 28, y: 30)); $0.move(to: .init(x: 28, y: 5)); $0.addLine(to: .init(x: 6, y: 30)) } }
            switch sign {
            case .wash(let w):
                draw { $0.move(to: .init(x: 3, y: 10)); $0.addLine(to: .init(x: 7, y: 28)); $0.addLine(to: .init(x: 27, y: 28)); $0.addLine(to: .init(x: 31, y: 10)); $0.move(to: .init(x: 4, y: 14)); $0.addCurve(to: .init(x: 17, y: 14), control1: .init(x: 8, y: 11), control2: .init(x: 12, y: 17)); $0.addCurve(to: .init(x: 30, y: 14), control1: .init(x: 22, y: 11), control2: .init(x: 26, y: 17)) }
                if w == .no { no() } else if w == .hand { draw { $0.move(to: .init(x: 24, y: 4)); $0.addCurve(to: .init(x: 13, y: 22), control1: .init(x: 20, y: 6), control2: .init(x: 11, y: 14)); $0.move(to: .init(x: 13, y: 22)); $0.addLine(to: .init(x: 20, y: 20)) } }
                else { c.draw(Text(w == .cold ? "20" : String(w.rawValue.dropFirst())).font(.system(size: 9.5, weight: .bold)).foregroundStyle(Theme.ink), at: .init(x: 17, y: 21.5)) }
            case .dry(let d):
                draw { $0.addRoundedRect(in: CGRect(x: 5, y: 5, width: 24, height: 24), cornerSize: .init(width: 2, height: 2)) }
                switch d { case .tumble, .noTumble: draw { $0.addEllipse(in: CGRect(x: 9, y: 9, width: 16, height: 16)) }; if d == .noTumble { no() }
                case .line: draw { $0.move(to: .init(x: 5, y: 7)); $0.addQuadCurve(to: .init(x: 29, y: 7), control: .init(x: 17, y: 19)) }
                case .flat: draw { $0.move(to: .init(x: 10, y: 17)); $0.addLine(to: .init(x: 24, y: 17)) } }
            case .iron(let i):
                draw { $0.move(to: .init(x: 4, y: 26)); $0.addLine(to: .init(x: 30, y: 26)); $0.addLine(to: .init(x: 27, y: 10)); $0.addLine(to: .init(x: 12, y: 10)); $0.move(to: .init(x: 4, y: 26)); $0.addCurve(to: .init(x: 27.6, y: 15), control1: .init(x: 5, y: 18), control2: .init(x: 12, y: 15)) }
                if i == .no { no() } else { dots(i == .low ? 1 : i == .medium ? 2 : 3, 21) }
            case .bleach(let b): draw { $0.move(to: .init(x: 17, y: 5)); $0.addLine(to: .init(x: 30, y: 28)); $0.addLine(to: .init(x: 4, y: 28)); $0.closeSubpath() }; if b == .no { no() }
            case .clean(let x): draw { $0.addEllipse(in: CGRect(x: 5, y: 5, width: 24, height: 24)) }; if x == .no { no() }
            }
        }
        .frame(width: size, height: size).accessibilityHidden(true)
    }
}

extension Care { var signs: [CareSign.Sign] { [wash.map(CareSign.Sign.wash), dry.map(CareSign.Sign.dry), iron.map(CareSign.Sign.iron), bleach.map(CareSign.Sign.bleach), clean.map(CareSign.Sign.clean)].compactMap { $0 } } }

struct CareRow: View {
    let care: Care
    var body: some View { FlowRow(spacing: 14) { ForEach(care.signs, id: \.self) { s in HStack(spacing: 8) { CareSign(sign: s, size: 30); Text(s.name).font(.subheadline) }.accessibilityElement(children: .combine) } } }
}

/// The label inside, copied sign by sign.
struct CareEditor: View {
    @Binding var care: Care
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            row("washing", Care.Wash.allCases, $care.wash) { .wash($0) }; row("drying", Care.Dry.allCases, $care.dry) { .dry($0) }; row("ironing", Care.Iron.allCases, $care.iron) { .iron($0) }
            row("bleach", Care.Bleach.allCases, $care.bleach) { .bleach($0) }; row("dry cleaning", Care.Clean.allCases, $care.clean) { .clean($0) }
        }
    }
    private func row<T: Hashable>(_ name: String, _ all: [T], _ value: Binding<T?>, _ sign: @escaping (T) -> CareSign.Sign) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(name).font(.subheadline).foregroundStyle(.quiet)
            ScrollView(.horizontal) {
                HStack(spacing: 8) { ForEach(all, id: \.self) { x in let on = value.wrappedValue == x
                    Button { value.wrappedValue = on ? nil : x } label: { VStack(spacing: 5) { CareSign(sign: sign(x)); Text(sign(x).name).font(.caption) }.padding(10).frame(minWidth: 74).background(.block, in: .rect(cornerRadius: 14)).overlay { if on { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.accent, lineWidth: 2.5) } }.contentShape(.rect) }
                        .buttonStyle(.plain).accessibilityLabel(sign(x).name).accessibilityAddTraits(on ? .isSelected : []) } }
            }
            .scrollIndicators(.hidden).scrollClipDisabled()
        }
    }
}
