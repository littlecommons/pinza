import Foundation

/// A drawing made in the editor: what it started from, a choice for every trait, and paint for every part.
/// Pieces from before it have none and keep their old drawing. `Piece.cut`, `pattern` and `colors` always hold the nearest
/// old description too, so that a copy still opens in version 1.0 (2), which skips this.
public struct Design: Codable, Hashable, Sendable {
    /// What it started from, such as "hoodie". It gives the name and which choices there are.
    public var form: String
    /// One option for each trait, by name.
    public var choices: [String: String]
    /// What is on or off: pockets, ruffles, rips.
    public var extras: [String]
    /// Only what was painted. A part without its own paint follows the piece.
    public var paints: [String: Paint]
    public var prints: [Print]
    /// Points that were dragged by hand, in centimeters from where they'd be. The names belong to the drawing.
    public var pulls: [String: Pull]
    public init(form: String, choices: [String: String] = [:], extras: [String] = [], paints: [String: Paint] = [:], prints: [Print] = [], pulls: [String: Pull] = [:]) { self.form = form; self.choices = choices; self.extras = extras; self.paints = paints; self.prints = prints; self.pulls = pulls }
    enum CodingKeys: CodingKey { case form, choices, extras, paints, prints, pulls }
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        form = try c.decode(String.self, forKey: .form); choices = try c.decodeIfPresent([String: String].self, forKey: .choices) ?? [:]; extras = try c.decode([String].self, forKey: .extras)
        paints = try c.decodeIfPresent([String: Paint].self, forKey: .paints) ?? [:]; prints = try c.decode([Print].self, forKey: .prints); pulls = try c.decodeIfPresent([String: Pull].self, forKey: .pulls) ?? [:]
    }

    /// The choice for a trait: only what this kind of thing offers is ever drawn.
    public subscript(_ t: Trait) -> String {
        get { let all = t.options(for: family); if let v = choices[t.rawValue], all.contains(where: { $0.id == v }) { return v }; return Form.named(form)?.choices[t.rawValue] ?? all.first?.id ?? "" }
        set { choices[t.rawValue] = newValue }
    }
    public func has(_ e: Extra) -> Bool { extras.contains(e.rawValue) }
    public mutating func set(_ e: Extra, _ on: Bool) { extras.removeAll { $0 == e.rawValue || on && e.excludes.map(\.rawValue).contains($0) }; if on { extras.append(e.rawValue); extras.sort() } }
    public var family: Family { Form.named(form)?.family ?? .fold }
}

/// How far a point was dragged. Both sides move alike unless `side` says which one does.
public struct Pull: Codable, Hashable, Sendable { public var x: Double, y: Double; public init(x: Double, y: Double) { self.x = (x * 10).rounded() / 10; self.y = (y * 10).rounded() / 10 } }

/// Color, fabric and pattern of one part.
public struct Paint: Codable, Hashable, Sendable {
    public var color: Tint
    public var fabric: Fabric
    public var weave: Weave
    /// The colors of the pattern. Where none was chosen it takes one that shows.
    public var more: [Tint]
    /// How large the pattern is, 1 is usual, and how far it's turned, in degrees.
    public var size: Double, angle: Double
    public init(_ color: Tint, _ fabric: Fabric = .plain, _ weave: Weave = .plain, more: [Tint] = [], size: Double = 1, angle: Double = 0) { self.color = color; self.fabric = fabric; self.weave = weave; self.more = more; self.size = size; self.angle = angle }
    enum CodingKeys: CodingKey { case color, fabric, weave, more, size, angle }
    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(try c.decode(Tint.self, forKey: .color), try c.decodeIfPresent(Fabric.self, forKey: .fabric) ?? .plain, try c.decodeIfPresent(Weave.self, forKey: .weave) ?? .plain, more: try c.decode([Tint].self, forKey: .more), size: try c.decodeIfPresent(Double.self, forKey: .size) ?? 1, angle: try c.decodeIfPresent(Double.self, forKey: .angle) ?? 0)
    }
    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self); try c.encode(color, forKey: .color); try c.encode(more, forKey: .more)
        if fabric != .plain { try c.encode(fabric, forKey: .fabric) }; if weave != .plain { try c.encode(weave, forKey: .weave) }; if size != 1 { try c.encode(size, forKey: .size) }; if angle != 0 { try c.encode(angle, forKey: .angle) }
    }
    /// The color number n of the pattern.
    public func second(_ n: Int = 0) -> Tint { if more.indices.contains(n) { return more[n] }; if n > 0, let last = more.last { return last.mixed(with: color, 0.5) }; return color.lightness > 55 ? .named("navy") : .named("cream") }
}

/// Something printed or sewn onto a piece, in centimeters from the middle of the top.
public struct Print: Codable, Hashable, Sendable, Identifiable {
    public enum What: Codable, Hashable, Sendable { case text(String, Letters), shape(Motif), lines([[Double]]) }
    public enum Letters: String, Codable, CaseIterable, Sendable { case plain, serif, round, sport, typed, hand }
    public var id: UUID, what: What, color: Tint
    /// `size` is its height.
    public var x: Double, y: Double, size: Double, angle: Double
    public init(id: UUID = UUID(), _ what: What, color: Tint, x: Double = 0, y: Double = 32, size: Double = 16, angle: Double = 0) { self.id = id; self.what = what; self.color = color; self.x = x; self.y = y; self.size = size; self.angle = angle }
}
public enum Motif: String, Codable, CaseIterable, Sendable { case heart, star, circle, square, triangle, bolt, moon, sun, flower, leaf, cloud, smile, cat, fish, bird, mushroom, cherry, wave, mountain, crown }

public enum Fabric: String, Codable, CaseIterable, Sendable {
    case plain, denim, leather, suede, knit, cable, ribbed, wool, tweed, fleece, teddy, fur, linen, canvas, corduroy, silk, satin, velvet, puffer, quilt, sheer, lace, mesh, sequins, straw
    public var name: String { switch self { case .plain: "smooth"; case .cable: "cable knit"; case .puffer: "puffed"; case .quilt: "quilted"; default: rawValue } }
}
public enum Weave: String, Codable, CaseIterable, Sendable {
    case plain, stripes, breton, pinstripes, gingham, tartan, checks, houndstooth, argyle, chevron, dots, flowers, bigflowers, tropical, palms, leaves, hearts, stars, waves, nordic, aztec, leopard, zebra, camo, tiedye, fade, halves, marble
    public var name: String { switch self { case .plain: "none"; case .bigflowers: "large flowers"; case .tiedye: "tie-dye"; case .fade: "fading"; case .halves: "two colors"; case .checks: "window checks"; case .breton: "thin stripes"; default: rawValue } }
    public var colors: Int { switch self { case .plain: 0; case .tartan, .argyle, .bigflowers, .tropical, .flowers, .nordic, .aztec, .camo, .tiedye, .marble, .leopard: 2; default: 1 } }
    /// How it is said within a name.
    var word: String? { switch self { case .plain, .halves, .fade, .marble: nil; case .stripes, .breton: "striped"; case .pinstripes: "pinstriped"; case .checks, .gingham: "checked"; case .dots: "dotted"; case .flowers, .bigflowers: "flowered"; case .hearts: "heart"; case .stars: "star"; case .waves: "wave"; case .palms, .tropical: "tropical"; case .leaves: "leaf"; case .nordic: "fair isle"; case .tiedye: "tie-dye"; default: rawValue } }
    /// The nearest pattern version 1.0 knows.
    var old: Pattern { switch self { case .plain: .plain; case .stripes, .breton, .nordic, .chevron, .zebra, .waves: .stripes; case .pinstripes: .pinstripes; case .gingham, .tartan, .checks, .houndstooth, .argyle, .aztec: .checks; case .dots, .hearts, .stars: .dots; case .flowers, .bigflowers, .tropical, .palms, .leaves: .flowers; case .leopard, .camo, .tiedye, .marble: .animal; case .halves, .fade: .blocks } }
}

/// Which drawing it is. What can be chosen depends on it.
public enum Family: String, CaseIterable, Sendable { case upper, dress, overall, trousers, skirt, drape, shoe, bag, hat, scarf, glove, belt, tie, glasses, jewelry, watch, sock, brief, bra, fold
    /// Hangs from its shoulders, rather than from its waist.
    public var hasShoulders: Bool { [.upper, .dress, .overall].contains(self) }
}

/// One part of a drawing, which can have its own paint and be touched.
public enum Part: String, Codable, CaseIterable, Sendable {
    case body, sleeves, collar, hood, lining, cuffs, hem, closing, pockets, belt, trim, below, under, elbows, apron
    case toe, counter, sole, heel, laces, straps, flap, metal, gem, lens, brim, band, pompom, face
    public var name: String { switch self { case .body: "main part"; case .below: "lower part"; case .under: "second piece"; case .closing: "buttons, zip"; case .counter: "back of the heel"; case .elbows: "patches"; case .trim: "edges"; case .metal: "metal"; case .face: "dial"; case .gem: "stone"; case .lens: "glass"; case .pompom: "pompom"; default: rawValue } }
}

public struct Option: Hashable, Sendable, Identifiable { public let id: String, name: String }

/// Something about the shape of which one option is chosen.
public enum Trait: String, CaseIterable, Sendable, Hashable {
    case fit, length, shoulders, hem, neck, collar, hood, sleeve, arm, cuff, closing, belt
    case waist, skirt, leg, top, ends
    case cover, toe, shaft, heel, sole, fasten
    case shape, handle, shut, brim

    public var name: String { switch self { case .arm: "sleeve shape"; case .sleeve: "sleeve length"; case .cuff: "cuffs"; case .leg: "legs"; case .top: "waistband"; case .ends: "hems"; case .shut: "closing"; case .cover: "upper"; case .fasten: "fastening"; case .waist: "seam at the waist"; case .skirt: "skirt"; default: rawValue } }

    public func options(for f: Family) -> [Option] { Self.table[Slot(trait: self, family: f)] ?? [] }
    private struct Slot: Hashable { let trait: Trait, family: Family }
    /// id, or id=name where they differ. The first is what's usual.
    private static let table: [Slot: [Option]] = {
        var t: [Slot: [Option]] = [:]
        func add(_ trait: Trait, _ families: [Family], _ text: String) {
            let all = text.split(separator: "|").map { x -> Option in let p = x.split(separator: "=", maxSplits: 1); return Option(id: String(p[0]), name: String(p.last!)) }
            for f in families { t[Slot(trait: trait, family: f)] = all }
        }
        let shoulders: [Family] = [.upper, .dress, .overall]
        add(.fit, shoulders, "slim|regular|loose|boxy|oversized")
        add(.length, [.upper], "ribs=very cropped|crop=cropped|waist=to the waist|hip=to the hip|long|thigh=to the thigh|knee=to the knee|calf|floor=to the floor")
        add(.length, [.dress, .skirt], "mini|knee=to the knee|midi|maxi|floor=to the floor")
        add(.length, [.overall, .trousers], "micro=very short|short|knee=to the knee|capri|cropped|long|extra=extra long")
        add(.length, [.sock], "low|ankle|calf|knee"); add(.length, [.drape], "short|regular|long"); add(.length, [.glove], "short|regular|long")
        add(.shoulders, shoulders, "set=regular|dropped|raglan|wide=wide straps|thin=thin straps|halter|one=one shoulder|off=off the shoulder|strapless")
        add(.hem, [.upper], "straight|ribbed|elastic|gathered|curved|split=side slits|raw=raw edge|tied=tied in front|sideknot=tied at the side|highlow=longer behind|slanted|points|ruffled|peplum|legs=closed, for a body")
        add(.hem, [.dress, .skirt], "straight|slit=side slit|highlow=longer behind|slanted|points|ruffled")
        add(.neck, shoulders, "round|tight=close and round|wide=wide and round|shallow=small v|v|deep=deep v|scoop|square|boat|sweetheart|high|mock=mock neck|keyhole|cowl|wrap")
        add(.collar, shoulders, "none|fine=thin band|rib=ribbed band|thick=thick band|shirt|buttondown=buttoned down|wing=long points|polo|camp=open collar|stand|round=round collar|notch=lapels|peak=peak lapels|shawl|sailor|funnel|bow|frill")
        add(.hood, shoulders, "none|hood|fur=with fur"); add(.hood, [.drape], "none|hood")
        add(.sleeve, shoulders, "none|cap|short|elbow|three=three quarter|long|extra=extra long")
        add(.arm, shoulders, "straight|slim|wide|puff=puffed|balloon|bell|flutter|kimono|batwing")
        add(.cuff, shoulders, "plain|ribbed|button=buttoned|turned|rolled=rolled up|gathered|raw=raw edge|lace|fur")
        add(.closing, shoulders, "none|buttons|half=a few buttons|zip|halfzip=half a zip|slantzip=crossed zip|double=two rows|snaps|toggles|knots|side=at the side|tie|lacing|open")
        add(.closing, [.skirt], "none|buttons|zip|side=at the side"); add(.closing, [.trousers], "fly|buttons|none|tie|zip"); add(.closing, [.drape], "none|buttons|clasp")
        add(.belt, shoulders, "none|tie=tied|leather|rope|elastic|sash=wide sash|chain"); add(.belt, [.skirt, .trousers], "none|leather|tie=tied|chain|rope")
        add(.waist, [.dress], "natural=at the waist|empire=under the bust|low|none"); add(.waist, [.overall], "natural=at the waist|none|bib")
        add(.skirt, [.dress, .skirt], "aline=a-line|full|straight|pencil|pleated|tiered|mermaid|wrap|bubble|tutu=tulle|kilt")
        add(.leg, [.trousers, .overall], "straight|skinny|slim|tapered|wide|baggy|bootcut|flared|barrel|harem|balloon")
        add(.top, [.trousers, .skirt], "band=regular|high|low|elastic|drawstring|paperbag=gathered|bib|yoke")
        add(.ends, [.trousers, .overall], "plain|turned|ribbed|gathered|frayed|split|feet=with feet|lace")
        add(.cover, [.shoe], "closed|sneaker|open=low cut|backless|slide|thong|straps|clog|sporty")
        add(.toe, [.shoe], "round|pointed|square|open")
        add(.shaft, [.shoe], "low|ankle|high|calf|knee|thigh=over the knee")
        add(.heel, [.shoe], "flat|low|block|high|thin=thin and high|wedge|platform")
        add(.sole, [.shoe], "thin|rubber|chunky|lug=deep tread|cork|rope")
        add(.fasten, [.shoe], "none|laces|strap|twostraps=two straps|velcro|ankle=around the ankle|tstrap=t-strap|buckle|zip|elastic|tassel|bow")
        add(.shape, [.bag], "tote|shoulder|crossbody|clutch|bucket|halfmoon=half moon|satchel|basket|backpack|sports=sports bag|waist=waist bag|purse|drawstring|suitcase")
        add(.handle, [.bag], "long|short|two=two handles|chain|none"); add(.shut, [.bag], "open|flap|zip|clasp|buckles")
        add(.shape, [.hat], "cap|bucket|fedora|sun=wide sun hat|boater|beanie|slouchy|beret|cowboy|visor|flat=flat cap|turban|headband|earflaps|straw=pointed straw hat|small=small round cap|hairbow=hair bow|earmuffs|tophat=top hat|helmet")
        add(.brim, [.hat], "regular|small|wide")
        add(.shape, [.scarf], "long|loop|square|shawl|hijab|neckerchief|wraps=wrapped twice")
        add(.shape, [.glove], "fingers|mittens|fingerless"); add(.shape, [.belt], "rolled|wide|thin|braces|chain")
        add(.shape, [.tie], "long|slim|knitted|bow=bow tie|bolo=string tie|square=pocket square"); add(.shape, [.glasses], "round|square|aviator|cat=cat eye|narrow|large|sport|half")
        add(.shape, [.jewelry], "necklace|pearls|chain|pendant|choker|hoops|studs|drops|ring|bracelet|bangles|brooch|anklet=charm bracelet|cufflinks|hairclip=hair clip")
        add(.shape, [.watch], "round|square|digital|pocket=pocket watch"); add(.handle, [.watch], "strap|links|mesh")
        add(.shape, [.sock], "plain|sport|toes=colored toes|ruffled|slipper"); add(.shape, [.brief], "brief|boxer|trunk|high|thong|shapewear")
        add(.shape, [.bra], "cups|soft|sport|bandeau|triangle|bikini|tankini=with a top"); add(.shape, [.drape], "poncho|cape|shawl|sari|wrapcloth=wrapped cloth|toga|robe")
        add(.shape, [.fold], "folded|towel|umbrella|apron")
        return t
    }()
}

/// Something about it that is there or not. Several at once.
public enum Extra: String, CaseIterable, Sendable, Hashable {
    case chest, chest2, patch, slant, flap, kangaroo, cargo, zipped, jeans
    case ruffles, lace, fringe, rips, sidestripe, epaulettes, elbows, stitches, pleats, smocking, embroidery, studs, bow, stormflap, reflective, piping, seams, apron, badge, snaps, tucks, train
    case toecap, brogue, stripe, tongue, furlined, pullon, wingtip
    case pocket, tassel, pompom, bandribbon, feather, buckle, charm
    public var name: String {
        switch self { case .chest: "chest pocket"; case .chest2: "two chest pockets"; case .patch: "patch pockets"; case .slant: "side pockets"; case .flap: "pockets with a flap"; case .kangaroo: "pouch pocket"; case .cargo: "leg pockets"; case .zipped: "zipped pockets"; case .jeans: "jeans pockets"
        case .sidestripe: "side stripes"; case .epaulettes: "shoulder straps"; case .elbows: "elbow patches"; case .stitches: "bright seams"; case .stormflap: "storm flap"; case .reflective: "reflective bands"; case .toecap: "toe cap"; case .brogue: "small holes"; case .stripe: "stripes at the side"; case .furlined: "fur lining"; case .pullon: "loop behind"; case .wingtip: "winged toe"; case .bandribbon: "ribbon"; case .snaps: "snap buttons"; case .train: "train"; default: rawValue } }
    var excludes: [Extra] { switch self { case .chest: [.chest2]; case .chest2: [.chest]; case .patch: [.slant, .flap, .kangaroo, .zipped]; case .slant: [.patch, .flap, .kangaroo, .zipped, .jeans]; case .flap: [.patch, .slant, .kangaroo, .zipped]; case .kangaroo: [.patch, .slant, .flap, .zipped]; case .zipped: [.patch, .slant, .flap, .kangaroo]; case .jeans: [.slant]; default: [] } }
}

/// A page of the editor: one region of the drawing, with everything about it. Touching a part opens the area it belongs to.
public struct Area: Hashable, Sendable, Identifiable {
    public let id: String, name: String, traits: [Trait], extras: [Extra], parts: [Part]
    init(_ id: String, _ name: String? = nil, _ traits: [Trait] = [], _ extras: [Extra] = [], _ parts: [Part] = []) { self.id = id; self.name = name ?? id; self.traits = traits; self.extras = extras; self.parts = parts }
}
extension Family {
    public var areas: [Area] {
        switch self {
        case .upper, .dress, .overall:
            var a = [Area("body", self == .upper ? "body" : "top", self == .upper ? [.fit, .length, .shoulders, .hem] : [.fit, .shoulders, .waist], [.seams, .stitches, .tucks, .smocking], [.body, .hem, .metal]),
                     Area("neck", nil, [.neck, .collar, .hood], [], [.collar, .hood, .lining]), Area("sleeves", nil, [.sleeve, .arm, .cuff], [.elbows, .epaulettes], [.sleeves, .cuffs, .elbows])]
            if self == .dress { a.append(Area("skirt", nil, [.skirt, .length, .hem], [.train, .apron], [.below, .apron])) }
            if self == .overall { a.append(Area("legs", nil, [.leg, .length, .ends], [.rips, .sidestripe, .cargo], [.below])) }
            return a + [Area("closing", nil, [.closing], self == .overall ? [] : [.snaps], [.closing]), Area("pockets", nil, [], [.chest, .chest2, .slant, .patch, .flap, .kangaroo] + (self == .overall ? [] : [.zipped]), [.pockets]), Area("belt", nil, [.belt], [], [.belt]),
                        Area("details", nil, [], [.ruffles] + (self == .overall ? [] : [.lace]) + [.fringe, .piping, .bow, .embroidery, .studs, .stormflap, .reflective, .badge], [.trim]), Area("second", "second piece", [], [], [.under])]
        case .trousers: return [Area("body", "legs", [.leg, .length, .ends], [.rips, .sidestripe, .pleats, .reflective], [.body, .cuffs]), Area("waist", nil, [.top, .closing], [.stitches], [.hem, .closing, .lining]), Area("pockets", nil, [], [.slant, .jeans, .cargo, .patch], [.pockets, .metal]), Area("belt", nil, [.belt], [], [.belt, .metal]), Area("details", nil, [], [.lace, .fringe, .embroidery, .studs, .piping], [.trim])]
        case .skirt: return [Area("body", "skirt", [.skirt, .length, .hem], [.train], [.body, .lining]), Area("waist", nil, [.top, .closing], [.stitches], [.hem, .closing]), Area("pockets", nil, [], [.slant, .patch, .cargo], [.pockets, .metal]), Area("belt", nil, [.belt], [], [.belt, .metal]), Area("details", nil, [], [.lace, .fringe, .ruffles, .embroidery, .studs, .piping], [.trim])]
        case .drape: return [Area("body", "shape", [.shape, .length, .hood], [.fringe, .piping, .embroidery], [.body, .trim, .under, .collar, .lining]), Area("closing", nil, [.closing], [], [.closing, .metal])]
        case .shoe: return [Area("body", "upper", [.cover, .toe, .shaft], [.toecap, .wingtip, .brogue, .stripe, .furlined, .pullon], [.body, .toe, .counter, .lining, .trim]), Area("sole", nil, [.heel, .sole], [], [.sole, .heel]), Area("closing", "fastening", [.fasten], [.tongue], [.laces, .straps, .metal])]
        case .bag: return [Area("body", "shape", [.shape], [.pocket, .piping, .fringe], [.body, .pockets, .trim, .lining]), Area("handles", nil, [.handle], [], [.straps]), Area("closing", nil, [.shut], [.tassel, .charm], [.flap, .metal])]
        case .hat: return [Area("body", "shape", [.shape, .brim], [.pompom, .bandribbon, .feather, .badge], [.body, .brim, .band, .pompom, .lining])]
        case .scarf: return [Area("body", "shape", [.shape], [.fringe, .piping], [.body, .trim, .lining])]
        case .glove: return [Area("body", "shape", [.shape, .length], [.furlined, .stitches], [.body, .cuffs])]
        case .belt: return [Area("body", "shape", [.shape], [.studs, .stitches], [.body, .metal])]
        case .tie: return [Area("body", "shape", [.shape], [], [.body, .metal])]
        case .glasses: return [Area("body", "shape", [.shape], [.charm], [.body, .lens])]
        case .jewelry: return [Area("body", "shape", [.shape], [.charm], [.body, .metal, .gem])]
        case .watch: return [Area("body", "shape", [.shape, .handle], [], [.metal, .straps, .face])]
        case .sock: return [Area("body", "shape", [.shape, .length], [], [.body, .toe, .cuffs])]
        case .brief: return [Area("body", "shape", [.shape], [.lace, .bow], [.body, .hem, .trim])]
        case .bra: return [Area("body", "shape", [.shape], [.lace, .bow], [.body, .straps, .under, .trim])]
        case .fold: return [Area("body", "shape", [.shape], [.piping], [.body, .trim, .pockets, .metal])]
        }
    }
}

extension Design {
    /// Whether choosing this makes a difference right now: there are no cuffs without sleeves.
    public func offers(_ t: Trait) -> Bool {
        guard t.options(for: family).count > 1 else { return false }
        let shoulders = self[.shoulders], hasNeck = !["thin", "halter", "strapless", "one", "off"].contains(shoulders), bib = self[.waist] == "bib"
        switch t {
        case .shoulders: return !bib
        case .sleeve: return !["thin", "halter", "strapless", "wide"].contains(shoulders) && !bib
        case .arm: return offers(.sleeve) && self[.sleeve] != "none"
        case .cuff: return offers(.arm) && self[.arm] != "kimono"
        case .neck: return !["one", "off"].contains(shoulders) && !bib && !["notch", "peak", "shawl", "camp"].contains(self[.collar])
        case .collar, .hood: return family == .drape || hasNeck && !bib
        case .closing: return !bib || family == .trousers
        case .shaft: return ["closed", "sneaker", "sporty"].contains(self[.cover])
        case .handle: return family != .bag || !["waist", "drawstring", "suitcase"].contains(self[.shape])
        case .brim: return !["beanie", "slouchy", "beret", "turban", "headband", "earflaps", "small", "hairbow", "earmuffs", "flat", "helmet"].contains(self[.shape])
        default: return true
        }
    }
}
extension Weave {
    /// Whether it can be made larger, and turned.
    public var scales: Bool { ![.plain, .fade, .halves].contains(self) }
    public var turns: Bool { ![.plain, .tiedye].contains(self) }
}
