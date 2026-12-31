import Model
import SwiftUI

/// The app's colors. Paper and ink are shared by every little commons app; hazel, the wood of a wardrobe, is this one's own.
/// The clothes bring all the other colors.
nonisolated enum Theme {
    static let paper = pair(0xF7F0E2, 0x1C1917)
    static let ink = pair(0x2A2521, 0xF0E7D9)
    static let quiet = pair(0x655A4E, 0xB5A999)
    static let line = pair(0xDFD3BF, 0x3A332D)
    /// Inside the closet.
    static let field = pair(0xD4BE9A, 0x3A2E22)
    static let fieldQuiet = pair(0x4A3826, 0xCFBDA1)
    /// The back of the closet, a little deeper.
    static let deep = pair(0xC2A87C, 0x2C231A)
    /// Blocks on paper that hold something to read or choose.
    static let block = pair(0xEADDC5, 0x2B251F)
    /// Something filled in, on the field: as light as paper. Like the notes in so la.
    static let lit = pair(0xF7F0E2, 0x5E4A36)
    /// A thin line on the field.
    static let fieldLine = pair(0xB79C70, 0x574634)
    static let wood = pair(0x9A6A3F, 0x86603C)
    static let woodDark = pair(0x75492A, 0x5F4229)
    static let accent = pair(0x5B3A24, 0xE0C296)
    static let onAccent = pair(0xF7F0E2, 0x2A1E14)
    static let alert = pair(0x8E2D1D, 0xF0957F)

    /// SwiftUI works colors out on whatever thread it draws on, so this must not belong to the main one.
    static func pair(_ light: UInt32, _ dark: UInt32) -> Color { Color(uiColor: UIColor { @Sendable in ui($0.userInterfaceStyle == .dark ? dark : light) }) }
    private static func ui(_ v: UInt32) -> UIColor { UIColor(red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255, alpha: 1) }
    static let edge: CGFloat = 18
}

extension ShapeStyle where Self == Color {
    static var paper: Color { Theme.paper }
    static var ink: Color { Theme.ink }
    static var quiet: Color { Theme.quiet }
    static var hair: Color { Theme.line }
    static var field: Color { Theme.field }
    static var fieldQuiet: Color { Theme.fieldQuiet }
    static var deep: Color { Theme.deep }
    static var block: Color { Theme.block }
    static var wood: Color { Theme.wood }
    static var walnut: Color { Theme.accent }
    static var onWalnut: Color { Theme.onAccent }
    static var alert: Color { Theme.alert }
}

extension Color { nonisolated init(_ t: Tint) { self.init(.sRGB, red: t.red, green: t.green, blue: t.blue) } }
extension Tint { init(_ c: Color) { let r = c.resolve(in: EnvironmentValues()); self.init(Double(r.red), Double(r.green), Double(r.blue)) } }

extension Font { static func serif(_ style: Font.TextStyle) -> Font { .system(style, design: .serif, weight: .medium) } }

enum Titles {
    /// Page titles in the app's own type. SwiftUI has no setting for them.
    static func dress() {
        func serif(_ size: CGFloat, _ style: UIFont.TextStyle) -> UIFont { UIFontMetrics(forTextStyle: style).scaledFont(for: UIFont(descriptor: UIFont.systemFont(ofSize: size, weight: .medium).fontDescriptor.withDesign(.serif)!, size: size)) }
        let ink = UIColor(Theme.ink)
        for (isEdge, a) in [(false, UINavigationBarAppearance()), (true, UINavigationBarAppearance())] {
            if isEdge { a.configureWithTransparentBackground() } else { a.configureWithDefaultBackground() }
            a.largeTitleTextAttributes = [.font: serif(36, .largeTitle), .foregroundColor: ink]
            a.titleTextAttributes = [.font: serif(18, .headline), .foregroundColor: ink]
            if isEdge { UINavigationBar.appearance().scrollEdgeAppearance = a } else { UINavigationBar.appearance().standardAppearance = a; UINavigationBar.appearance().compactAppearance = a }
        }
    }
}

/// The name, contact and page all come from Brand.xcconfig.
enum Brand {
    private static func info(_ key: String) -> String { Bundle.main.object(forInfoDictionaryKey: key) as? String ?? "" }
    static let name = info("CFBundleDisplayName")
    /// Every app shares these addresses, so the subject says which app it's about.
    static let mail = letter(to: info("BrandContact"))
    static let privacyMail = letter(to: info("BrandPrivacy"))
    private static func letter(to who: String) -> URL { URL(string: "mailto:\(who)@littlecommons.org?subject=\(name)")! }
    static let site = URL(string: "https://littlecommons.org")!
    static let page = site.appending(path: info("BrandPage"))
    static let source = URL(string: "https://github.com/littlecommons/pinza")!
    static let version = info("CFBundleShortVersionString")
}

enum Say {
    static func number(_ v: Double, _ digits: Int = 2) -> String { v.formatted(.number.precision(.fractionLength(0...digits)).grouping(.never)) }
    static func count(_ n: Int, _ one: String, _ many: String? = nil) -> String { "\(n) \(n == 1 ? one : many ?? one + "s")" }
    static func day(_ d: Day, from today: Day = .today) -> String {
        switch d.days(until: today) {
        case 0: "today"; case 1: "yesterday"; case -1: "tomorrow"
        case 2...6: d.date.formatted(.dateTime.weekday(.wide)).lowercased()
        default: (d.year == today.year ? d.date.formatted(.dateTime.day().month(.wide)) : d.date.formatted(.dateTime.day().month(.abbreviated).year())).lowercased()
        }
    }
    static func ago(_ d: Day, from today: Day = .today) -> String {
        let n = d.days(until: today)
        return switch n { case ...0: "today"; case 1: "yesterday"; case 2..<14: "\(n) days ago"; case 14..<60: "\(n / 7) weeks ago"; case 60..<730: "\(n / 30) months ago"; default: "\(n / 365) years ago" }
    }
    static func money(_ v: Double, _ currency: String?) -> String { v.formatted(.currency(code: currency ?? Locale.current.currency?.identifier ?? "EUR").precision(.fractionLength(v < 100 && v != v.rounded() ? 2 : 0))) }
    static func state(_ s: Closet.State) -> String {
        switch s {
        case .ready(nil): "ready to wear"; case .ready(let n?): n == 1 ? "ready, then it needs a wash" : "ready for \(n) more wears"
        case .due: "needs a wash"; case .basket: "in the basket"; case .washing: "in the wash"; case .lent: "lent"; case .gone: "gone"
        }
    }
}
