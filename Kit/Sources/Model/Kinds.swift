import Foundation

/// Where a kind hangs in the closet. The order is the order of the shelves.
public enum Shelf: String, Codable, CaseIterable, Sendable, Hashable {
    case tops, layers, bottoms, whole, shoes, accessories, underneath
    public var name: String {
        switch self { case .tops: "tops"; case .layers: "layers"; case .bottoms: "bottoms"; case .whole: "dresses"; case .shoes: "shoes"; case .accessories: "accessories"; case .underneath: "underneath" }
    }
    /// Hangs from a rail. The rest stands on a shelf.
    public var hangs: Bool { switch self { case .tops, .layers, .bottoms, .whole: true; default: false } }
}

public enum Sleeve: String, Codable, CaseIterable, Sendable { case none, short, elbow, long
    public var name: String { switch self { case .none: "no sleeves"; case .short: "short sleeves"; case .elbow: "elbow sleeves"; case .long: "long sleeves" } } }
public enum Neck: String, Codable, CaseIterable, Sendable { case crew, v, scoop, square, high, straps
    public var name: String { switch self { case .crew: "round neck"; case .v: "v-neck"; case .scoop: "deep neck"; case .square: "square neck"; case .high: "high neck"; case .straps: "straps" } } }
public enum Length: String, Codable, CaseIterable, Sendable { case short, regular, long, full
    /// What the length is called depends on what it is.
    public func name(for kind: Kind) -> String {
        switch kind {
        case .skirt, .dress: switch self { case .short: "mini"; case .regular: "to the knee"; case .long: "midi"; case .full: "maxi" }
        case .jeans, .trousers, .joggers, .leggings, .jumpsuit: switch self { case .short: "short"; case .regular: "cropped"; case .long: "long"; case .full: "extra long" }
        case .shorts: self == .short ? "short" : "to the knee"
        case .boots: self == .short ? "ankle" : self == .regular ? "calf" : "knee"
        case .socks: self == .short ? "low" : self == .regular ? "ankle" : "long"
        default: switch self { case .short: "cropped"; case .regular: "regular"; case .long: "long"; case .full: "very long" }
        }
    } }
public enum Fit: String, Codable, CaseIterable, Sendable { case slim, straight, wide, flared, pleated
    public var name: String { rawValue } }
public enum Front: String, Codable, CaseIterable, Sendable { case plain, buttons, zip, double, hood, pocket
    public var name: String { switch self { case .plain: "plain"; case .buttons: "buttons"; case .zip: "zip"; case .double: "double row"; case .hood: "hood"; case .pocket: "pocket" } } }
public enum Pattern: String, Codable, CaseIterable, Sendable { case plain, stripes, pinstripes, checks, dots, flowers, blocks, knit, animal
    public var name: String { switch self { case .plain: "plain"; case .stripes: "stripes"; case .pinstripes: "pinstripes"; case .checks: "checks"; case .dots: "dots"; case .flowers: "flowers"; case .blocks: "two colors"; case .knit: "cable knit"; case .animal: "spots" } }
    /// How it is said within a name. Plain isn't said.
    var word: String? { switch self { case .stripes: "striped"; case .pinstripes: "pinstriped"; case .checks: "checked"; case .dots: "dotted"; case .flowers: "flowered"; case .animal: "spotted"; case .plain, .blocks, .knit: nil } } }

public enum Kind: String, Codable, CaseIterable, Sendable, Hashable, Identifiable {
    case tshirt, top, shirt, polo, knitwear, sweatshirt
    case cardigan, vest, blazer, jacket, raincoat, coat
    case jeans, trousers, joggers, leggings, shorts, skirt
    case dress, jumpsuit
    case sneakers, shoes, heels, boots, sandals, slippers
    case hat, cap, beanie, scarf, gloves, belt, bag, backpack, tie, glasses, jewelry, watch
    case underwear, bra, socks, tights, pajamas, swimwear
    case other

    public var id: String { rawValue }
    public var name: String {
        switch self { case .tshirt: "t-shirt"; case .shoes: "leather shoes"; case .bag: "bag"; case .top: "top"; case .knitwear: "jumper"; case .pajamas: "pajamas"; case .other: "something else"; default: rawValue }
    }
    /// For the title of a rail and for counting.
    public var plural: String {
        switch self {
        case .knitwear: "jumpers"; case .dress: "dresses"; case .watch: "watches"; case .scarf: "scarves"; case .other: "other things"; case .tshirt: "t-shirts"
        case .jeans, .trousers, .joggers, .leggings, .shorts, .sneakers, .heels, .boots, .sandals, .slippers, .gloves, .glasses, .jewelry, .underwear, .socks, .tights, .pajamas, .swimwear, .shoes: name
        default: name + "s"
        }
    }
    public var group: Shelf {
        switch self {
        case .tshirt, .top, .shirt, .polo, .knitwear, .sweatshirt: .tops
        case .cardigan, .vest, .blazer, .jacket, .raincoat, .coat: .layers
        case .jeans, .trousers, .joggers, .leggings, .shorts, .skirt: .bottoms
        case .dress, .jumpsuit: .whole
        case .sneakers, .shoes, .heels, .boots, .sandals, .slippers: .shoes
        case .hat, .cap, .beanie, .scarf, .gloves, .belt, .bag, .backpack, .tie, .glasses, .jewelry, .watch, .other: .accessories
        case .underwear, .bra, .socks, .tights, .pajamas, .swimwear: .underneath
        }
    }

    /// How many wears before a wash is usual. An ordinary starting point that everyone can change; nil is never counted.
    public var usualWears: Int? {
        switch self {
        case .tshirt, .top, .polo, .underwear, .socks, .tights, .leggings, .swimwear: 1
        case .shirt, .dress, .bra: 2
        case .shorts, .skirt, .joggers, .jumpsuit, .sweatshirt, .pajamas: 3
        case .knitwear, .cardigan, .vest, .trousers: 5
        case .jeans: 7
        case .scarf, .beanie, .gloves: 15
        default: nil
        }
    }

    // MARK: What can be chosen for the drawing. The first is what a new one starts with.

    public var sleeves: [Sleeve] {
        switch self { case .tshirt, .polo: [.short, .elbow, .long]; case .shirt, .knitwear, .sweatshirt: [.long, .elbow, .short]; case .dress, .jumpsuit: [.short, .none, .elbow, .long]; case .pajamas: [.long, .short]; default: [] }
    }
    public var necks: [Neck] {
        switch self { case .tshirt: [.crew, .v, .scoop]; case .top: [.scoop, .straps, .crew, .v, .square, .high]; case .knitwear: [.crew, .v, .high]; case .dress, .jumpsuit: [.crew, .v, .scoop, .square, .straps, .high]; default: [] }
    }
    public var lengths: [Length] {
        switch self {
        case .tshirt, .top, .shirt, .knitwear, .sweatshirt, .cardigan, .jacket: [.regular, .short, .long]
        case .coat, .raincoat: [.long, .regular, .full]
        case .jeans, .trousers, .joggers, .leggings, .jumpsuit: [.long, .regular]
        case .shorts: [.short, .regular]
        case .skirt, .dress: [.regular, .short, .long, .full]
        case .boots: [.short, .regular, .long]
        case .socks: [.regular, .short, .long]
        default: []
        }
    }
    public var fits: [Fit] {
        switch self { case .jeans, .trousers: [.straight, .slim, .wide, .flared]; case .skirt: [.flared, .straight, .pleated]; case .dress: [.flared, .straight, .pleated]; case .jumpsuit: [.straight, .wide]; default: [] }
    }
    public var fronts: [Front] {
        switch self {
        case .tshirt, .shirt: [.plain, .pocket]
        case .sweatshirt: [.plain, .hood, .zip]
        case .cardigan: [.buttons, .plain]
        case .vest: [.zip, .buttons]
        case .blazer: [.buttons, .double]
        case .jacket: [.zip, .buttons, .hood]
        case .coat: [.buttons, .double, .hood]
        default: []
        }
    }
    public var patterns: [Pattern] {
        switch self {
        case .knitwear, .cardigan, .beanie, .scarf, .gloves: [.plain, .stripes, .knit, .checks, .dots, .blocks]
        case .belt, .watch, .jewelry, .glasses: [.plain]
        case .jeans, .shoes, .heels, .boots, .sandals, .hat, .backpack, .slippers, .other: [.plain, .animal]
        case .sneakers, .cap, .bag: [.plain, .blocks, .stripes, .checks]
        default: Pattern.allCases.filter { $0 != .knit }
        }
    }
    /// What a new one of this kind looks like before anybody chooses anything.
    public var usualCut: Cut { Cut(sleeve: sleeves.first, neck: necks.first, length: lengths.first, fit: fits.first, front: fronts.first) }
    public var usualColor: Tint {
        switch self {
        case .jeans: .named("denim"); case .trousers, .blazer: .named("navy"); case .coat: .named("camel"); case .shoes, .belt, .boots: .named("brown"); case .tshirt, .sneakers, .shirt, .underwear, .socks: .named("white")
        case .jewelry: .named("gold"); case .watch: .named("silver"); case .raincoat: .named("mustard"); case .knitwear, .scarf: .named("rust"); case .cardigan, .beanie: .named("olive"); case .dress: .named("terracotta"); case .bag: .named("chocolate"); case .skirt: .named("plum")
        case .hat: .named("sand"); case .cap: .named("green"); case .swimwear: .named("teal"); case .sweatshirt, .joggers: .named("light grey"); case .shorts: .named("beige"); case .polo: .named("sage"); case .pajamas: .named("light blue"); case .backpack, .vest: .named("mustard"); case .top: .named("blush"); case .tie: .named("burgundy"); case .other: .named("sage")
        default: .named("black")
        }
    }
}

/// How a piece is cut, as far as it was said. Only what fits the kind is ever drawn.
public struct Cut: Codable, Hashable, Sendable {
    public var sleeve: Sleeve?
    public var neck: Neck?
    public var length: Length?
    public var fit: Fit?
    public var front: Front?
    public init(sleeve: Sleeve? = nil, neck: Neck? = nil, length: Length? = nil, fit: Fit? = nil, front: Front? = nil) { self.sleeve = sleeve; self.neck = neck; self.length = length; self.fit = fit; self.front = front }
    /// The same cut on another kind: what doesn't exist there becomes what's usual.
    public func fitted(to k: Kind) -> Cut {
        func pick<T: Equatable>(_ v: T?, _ from: [T]) -> T? { v.flatMap { from.contains($0) ? $0 : nil } ?? from.first }
        return Cut(sleeve: pick(sleeve, k.sleeves), neck: pick(neck, k.necks), length: pick(length, k.lengths), fit: pick(fit, k.fits), front: pick(front, k.fronts))
    }
}
