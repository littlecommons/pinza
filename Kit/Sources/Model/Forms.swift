import Foundation

/// A good place to start: something people have a word for, drawn right before anybody changes it.
public struct Form: Identifiable, Sendable {
    public let id: String, name: String
    /// What it counts as for shelves, washing and older versions.
    public let kind: Kind
    public let family: Family
    /// Other words people look for.
    public let words: String
    public let design: Design
    public var choices: [String: String] { design.choices }

    public static func named(_ id: String) -> Form? { byID[id] }
    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    public static func of(_ s: Shelf) -> [Form] { all.filter { $0.kind.group == s } }
    /// The form that is this kind, without anything special.
    public static func usual(for k: Kind) -> Form { named(usual[k] ?? k.rawValue) ?? all[0] }
    private static let usual: [Kind: String] = [.knitwear: "jumper", .vest: "puffervest", .coat: "overcoat", .shoes: "oxfords", .heels: "heels", .boots: "chelsea", .hat: "fedora", .bag: "shoulderbag", .jewelry: "necklace", .underwear: "briefs", .swimwear: "swimsuit", .jacket: "bomber"]
    public static func find(_ text: String) -> [Form] {
        let t = text.lowercased().split(separator: " ").map { $0.replacing("-", with: "") }; guard !t.isEmpty else { return [] }
        func fit(_ f: Form) -> Int? {
            let own = f.name.replacing("-", with: ""), said = [f.name, f.words, f.kind.name, f.kind.group.name].joined(separator: " ")
            // "v-neck", "vneck" and "v neck" are the same.
            let hay = said.replacing("-", with: "") + " " + said.replacing("-", with: " ")
            guard t.allSatisfy({ w in hay.split(separator: " ").contains { $0.hasPrefix(w) } }) else { return nil }; return own.hasPrefix(t[0]) ? 0 : own.contains(t[0]) ? 1 : 2
        }
        return all.compactMap { f in fit(f).map { ($0, f) } }.enumerated().sorted { ($0.element.0, $0.offset) < ($1.element.0, $1.offset) }.map(\.element.1)
    }

    private static let base: [Family: String] = [
        .upper: "fit:regular length:hip shoulders:set hem:straight neck:round collar:none hood:none sleeve:short arm:straight cuff:plain closing:none belt:none",
        .dress: "fit:slim length:knee shoulders:set hem:straight neck:round collar:none hood:none sleeve:short arm:straight cuff:plain closing:none belt:none waist:natural skirt:aline",
        .overall: "fit:slim length:long shoulders:set neck:round collar:none hood:none sleeve:short arm:straight cuff:plain closing:none belt:none waist:natural leg:straight ends:plain",
        .trousers: "leg:straight length:long top:band closing:fly ends:plain belt:none", .skirt: "skirt:aline length:knee hem:straight top:band closing:none belt:none",
        .drape: "shape:poncho length:regular hood:none closing:none", .shoe: "cover:closed toe:round shaft:low heel:flat sole:thin fasten:none", .bag: "shape:shoulder handle:long shut:flap",
        .hat: "shape:cap brim:regular", .scarf: "shape:long", .glove: "shape:fingers length:regular", .belt: "shape:rolled", .tie: "shape:long", .glasses: "shape:square", .jewelry: "shape:necklace", .watch: "shape:round handle:strap", .sock: "shape:plain length:calf", .brief: "shape:brief", .bra: "shape:cups", .fold: "shape:folded",
    ]

    // id | name | kind | family | other words | recipe
    public static let all: [Form] = table.split(separator: "\n").map { row in
        let p = row.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
        let family = Family(rawValue: p[3])!
        var d = Design(form: p[0]); let wrong = d.read(base[family]! + " " + p[5], family: family); assert(wrong.isEmpty, "\(p[0]): \(wrong)")
        return Form(id: p[0], name: p[1], kind: Kind(rawValue: p[2])!, family: family, words: p[4], design: d)
    }
    private static let table = """
    tshirt|t-shirt|tshirt|upper|tee shirt crew|collar:fine body=white
    boxytee|boxy t-shirt|tshirt|upper|tee square wide|collar:fine fit:boxy body=cream
    croptee|cropped t-shirt|tshirt|upper|tee crop short|collar:fine length:crop body=butter
    bigtee|oversized t-shirt|tshirt|upper|tee large loose baggy skate|collar:fine fit:oversized shoulders:dropped body=charcoal
    babytee|fitted t-shirt|tshirt|upper|baby tee tight slim small cropped|collar:fine fit:slim length:waist neck:tight arm:slim body=pink
    veetee|v-neck t-shirt|tshirt|upper|tee vneck|collar:fine neck:v body=light_grey
    mocktee|mock-neck t-shirt|tshirt|upper|tee turtleneck low high stand collar|neck:mock body=sage
    ringer|ringer t-shirt|tshirt|upper|tee contrast trim retro|collar:fine cuff:ribbed body=white collar=red cuffs=red
    longtee|long-sleeved t-shirt|tshirt|upper|tee longsleeve|collar:fine sleeve:long body=navy
    muscletee|sleeveless t-shirt|tshirt|upper|tee muscle tank gym|collar:fine sleeve:none shoulders:dropped body=grey
    tank|tank top|top|upper|vest sleeveless undershirt|shoulders:wide neck:scoop sleeve:none fit:slim length:hip body=grey
    top|top|top|upper|blouse sleeveless|sleeve:none neck:scoop fit:slim length:waist body=blush
    camisole|camisole|top|upper|cami strappy spaghetti|shoulders:thin neck:v sleeve:none fit:slim length:waist body=cream/satin
    blouse|blouse|shirt|upper|shirt top|neck:v sleeve:long arm:balloon cuff:gathered length:waist body=light_blue
    tunic|tunic|top|upper|long top|length:thigh sleeve:three arm:wide neck:keyhole hem:split body=terracotta
    bodysuit|bodysuit|top|upper|body leotard|fit:slim hem:legs neck:scoop sleeve:long arm:slim length:hip body=black
    corset|corset|top|upper|bustier bodice|shoulders:strapless neck:sweetheart sleeve:none fit:slim length:waist hem:points closing:lacing +seams body=burgundy/satin
    shirt|shirt|shirt|upper|button up oxford dress shirt|collar:shirt sleeve:long cuff:button length:long hem:curved closing:buttons body=white
    campshirt|open-collar shirt|shirt|upper|camp cuban bowling hawaiian holiday|collar:camp sleeve:short cuff:plain fit:boxy hem:straight closing:buttons body=butter
    bandshirt|collarless shirt|shirt|upper|grandad band mandarin linen|collar:stand sleeve:long cuff:button length:long hem:curved closing:buttons body=cream/linen
    bigshirt|oversized shirt|shirt|upper|loose boyfriend large|collar:shirt sleeve:long cuff:button fit:oversized shoulders:dropped length:long hem:curved closing:buttons body=light_blue
    polo|polo|polo|upper|polo shirt golf|collar:polo closing:half cuff:ribbed body=sage
    henley|henley|tshirt|upper|buttoned tee|collar:fine closing:half sleeve:long arm:slim body=grey
    football|football shirt|tshirt|upper|soccer jersey sports kit|neck:v collar:rib cuff:ribbed fit:loose body=red/mesh collar=white
    jersey|jersey|top|upper|basketball sports kit vest|shoulders:wide neck:v sleeve:none fit:loose length:long +piping body=blue/mesh trim=white
    sportstop|sports top|tshirt|upper|running gym training base layer|fit:slim arm:slim +reflective body=teal
    rashguard|rash guard|swimwear|upper|swim shirt surf|fit:slim sleeve:long arm:slim collar:stand shoulders:raglan body=navy sleeves=teal
    jumper|jumper|knitwear|upper|sweater pullover knit turtleneck|fit:loose sleeve:long cuff:ribbed hem:ribbed collar:rib body=rust/knit
    rollneck|roll-neck jumper|knitwear|upper|turtleneck polo neck sweater high|fit:loose sleeve:long cuff:ribbed hem:ribbed neck:high body=cream/knit
    veejumper|v-neck jumper|knitwear|upper|sweater vneck|fit:regular sleeve:long cuff:ribbed hem:ribbed neck:v collar:rib body=navy/knit
    cropjumper|cropped jumper|knitwear|upper|sweater crop boxy|fit:boxy length:crop sleeve:long cuff:ribbed hem:ribbed collar:rib body=pink/knit
    halfzipjumper|half-zip jumper|knitwear|upper|sweater quarter zip troyer|fit:regular sleeve:long cuff:ribbed hem:ribbed collar:stand closing:halfzip body=forest/ribbed
    slipover|slipover|knitwear|upper|sweater vest knitted tank|sleeve:none neck:v collar:rib hem:ribbed body=camel/knit
    sweatshirt|sweatshirt|sweatshirt|upper|sweater crewneck|fit:loose sleeve:long cuff:ribbed hem:ribbed collar:rib body=light_grey
    hoodie|hoodie|sweatshirt|upper|hooded sweatshirt sweater zip|fit:loose sleeve:long cuff:ribbed hem:ribbed hood:hood +kangaroo body=light_grey
    fleece|fleece|sweatshirt|upper|fleece jacket pullover|fit:loose sleeve:long cuff:gathered collar:stand closing:halfzip body=forest/fleece
    cardigan|cardigan|cardigan|upper|knitted jacket|fit:loose sleeve:long cuff:ribbed hem:ribbed neck:v collar:rib closing:buttons body=olive/knit
    bolero|bolero|cardigan|upper|shrug|length:crop sleeve:three closing:open hem:curved body=cream/knit
    kimonojacket|light jacket|cardigan|upper|kimono jacket cover up beach|sleeve:elbow arm:kimono closing:open length:thigh +slant body=teal//bigflowers(cream,orange)
    waistcoat|waistcoat|vest|upper|suit vest gilet|sleeve:none neck:deep fit:slim length:waist hem:points closing:buttons +slant body=charcoal/wool
    puffervest|puffer vest|vest|upper|gilet body warmer bodywarmer|sleeve:none collar:stand closing:zip hem:gathered fit:loose +zipped body=mustard/puffer
    workvest|utility vest|vest|upper|fishing safari safety|sleeve:none neck:v closing:zip fit:loose +flap +chest2 body=beige/canvas
    blazer|blazer|blazer|upper|sports coat jacket suit jacket|collar:notch neck:deep sleeve:long length:long closing:buttons +flap body=navy
    bigblazer|oversized blazer|blazer|upper|loose boyfriend jacket|collar:notch neck:deep fit:oversized shoulders:dropped sleeve:long length:long closing:buttons +flap body=grey/wool
    suit|suit|blazer|upper|two piece trousers tuxedo costume|collar:notch neck:deep sleeve:long length:long closing:buttons +flap body=charcoal
    bomber|bomber jacket|jacket|upper|jacket flight|fit:loose length:waist sleeve:long cuff:ribbed hem:ribbed collar:rib closing:zip +slant body=olive
    varsity|college jacket|jacket|upper|varsity letterman baseball|fit:loose length:waist sleeve:long cuff:ribbed hem:ribbed collar:rib closing:snaps +slant body=navy/wool sleeves=cream/leather
    biker|biker jacket|jacket|upper|leather motorcycle|collar:notch neck:v sleeve:long arm:slim length:waist closing:slantzip +zipped body=black/leather
    trucker|denim jacket|jacket|upper|jean jacket trucker|collar:shirt sleeve:long length:waist cuff:button hem:gathered closing:buttons +chest2 +seams body=denim/denim
    puffer|puffer jacket|jacket|upper|down padded winter|fit:loose collar:funnel sleeve:long cuff:gathered hem:gathered closing:zip +slant body=black/puffer
    windbreaker|windbreaker|jacket|upper|shell track wind running|fit:loose hood:hood sleeve:long cuff:gathered hem:gathered closing:zip +zipped body=teal sleeves=navy
    overshirt|overshirt|jacket|upper|shacket shirt jacket|collar:shirt fit:loose sleeve:long cuff:button length:long closing:buttons +chest2 body=camel/wool
    trackjacket|track jacket|jacket|upper|sports training|collar:stand sleeve:long cuff:ribbed hem:ribbed closing:zip +sidestripe +zipped body=navy trim=white
    raincoat|raincoat|raincoat|upper|rain jacket mac|fit:loose hood:hood sleeve:long length:thigh closing:snaps +flap body=mustard
    overcoat|coat|coat|upper|overcoat wool winter|collar:notch neck:v fit:loose sleeve:long length:knee closing:buttons +slant body=camel/wool
    trench|trench coat|coat|upper|trenchcoat mac rain|collar:peak neck:v fit:loose sleeve:long length:knee closing:double belt:tie +slant +epaulettes +stormflap body=beige
    parka|parka|coat|upper|winter anorak|fit:loose hood:fur sleeve:long length:thigh closing:zip belt:elastic +flap body=forest/canvas hood=forest
    duffle|duffle coat|coat|upper|toggle|fit:loose hood:hood sleeve:long length:thigh closing:toggles +patch body=navy/wool
    peacoat|pea coat|coat|upper|navy sailor double breasted|collar:peak neck:v fit:regular sleeve:long length:long closing:double +slant body=navy/wool
    downcoat|puffer coat|coat|upper|long down padded winter|fit:loose hood:hood sleeve:long length:knee cuff:gathered closing:zip +slant body=black/puffer
    robe|dressing gown|pajamas|upper|bathrobe robe terry|neck:wrap collar:shawl fit:loose sleeve:long length:knee closing:tie belt:tie +patch body=white/fleece
    labcoat|work coat|coat|upper|lab doctor chef apron|collar:notch neck:v sleeve:long length:knee closing:buttons +chest +patch body=white
    jeans|jeans|jeans|trousers|denim trousers pants|+jeans +stitches body=denim/denim
    skinnyjeans|skinny jeans|jeans|trousers|tight denim pants|leg:skinny +jeans +stitches body=charcoal/denim
    momjeans|tapered jeans|jeans|trousers|mom high waisted denim pants|leg:tapered top:high length:cropped +jeans +stitches body=light_blue/denim
    widejeans|wide jeans|jeans|trousers|wide leg denim pants|leg:wide top:high +jeans +stitches body=denim/denim
    baggyjeans|baggy jeans|jeans|trousers|loose skate denim pants|leg:baggy top:low +jeans +stitches body=light_blue/denim
    bootcutjeans|bootcut jeans|jeans|trousers|boot cut denim pants|leg:bootcut +jeans +stitches body=navy/denim
    flaredjeans|flared jeans|jeans|trousers|flares bell bottoms denim pants|leg:flared top:high +jeans +stitches body=denim/denim
    trousers|trousers|trousers|trousers|pants slacks suit|+slant body=navy
    chinos|chinos|trousers|trousers|pants cotton|leg:slim +slant body=beige
    cargo|cargo trousers|trousers|trousers|pants combat work|leg:wide +cargo +slant body=olive/canvas
    joggers|joggers|joggers|trousers|sweatpants track pants jogging bottoms|leg:tapered top:drawstring closing:none ends:ribbed +slant body=light_grey
    trackpants|track trousers|joggers|trousers|sports training pants|top:elastic closing:none +sidestripe +slant body=navy trim=white
    leggings|leggings|leggings|trousers|tights yoga running|leg:skinny top:high closing:none body=black
    harem|harem trousers|trousers|trousers|pants aladdin yoga loose|leg:harem top:elastic closing:none ends:gathered body=teal
    culottes|culottes|trousers|trousers|wide cropped pants|leg:wide length:capri top:high +pleats body=rust
    palazzo|wide trousers|trousers|trousers|palazzo pants loose linen|leg:wide top:paperbag closing:none belt:tie body=cream/linen
    skitrousers|ski trousers|trousers|trousers|snow salopettes pants|leg:wide top:bib closing:zip +zipped body=blue/puffer
    shorts|shorts|shorts|trousers|short trousers bermuda|length:short +slant body=beige
    denimshorts|denim shorts|shorts|trousers|jean short|length:micro ends:turned +jeans +stitches body=denim/denim
    sportsshorts|sports shorts|shorts|trousers|gym running basketball football|length:short leg:wide top:drawstring closing:none ends:split +sidestripe body=black trim=white
    swimshorts|swim shorts|swimwear|trousers|trunks boardshorts bathing|length:short leg:wide top:drawstring closing:none +slant body=teal
    skirt|skirt|skirt|skirt|a-line|body=plum
    miniskirt|mini skirt|skirt|skirt|short|length:mini body=red
    pencilskirt|pencil skirt|skirt|skirt|office narrow tight|skirt:pencil top:high body=black
    pleatedskirt|pleated skirt|skirt|skirt|pleats tennis school|skirt:pleated length:midi body=sage
    longskirt|long skirt|skirt|skirt|maxi|skirt:tiered length:maxi top:elastic body=cream
    kilt|kilt|skirt|skirt|scottish tartan|skirt:kilt belt:leather belt=black/leather metal=silver body=red/wool/tartan(forest,navy)
    sarong|sarong|skirt|skirt|pareo lungi wrap longyi|skirt:wrap length:maxi top:low body=orange//leaves(cream)
    apronskirt|apron|other|fold|kitchen cook|shape:apron body=rust/canvas
    dress|dress|dress|dress|summer day frock|body=terracotta
    teedress|t-shirt dress|dress|dress|tee oversized boxy|collar:fine fit:boxy waist:none skirt:straight length:mini body=grey
    shiftdress|shift dress|dress|dress|straight sixties|fit:regular sleeve:none neck:boat waist:none skirt:straight length:mini body=orange
    fitteddress|fitted dress|dress|dress|bodycon tight pencil sheath|sleeve:none neck:square waist:none skirt:pencil body=black
    fulldress|full-skirted dress|dress|dress|skater swing fifties fit and flare|sleeve:none neck:sweetheart shoulders:wide skirt:full body=red
    empiredress|empire dress|dress|dress|high waist long|neck:scoop sleeve:cap waist:empire length:maxi body=sage
    wrapdress|wrap dress|dress|dress|v neck|neck:wrap skirt:wrap sleeve:short arm:flutter closing:tie body=forest
    shirtdress|shirt dress|dress|dress|button|collar:shirt closing:buttons sleeve:elbow cuff:turned belt:tie body=light_blue
    slipdress|slip dress|dress|dress|satin evening night|shoulders:thin neck:cowl sleeve:none waist:none skirt:straight length:midi body=burgundy/satin
    gown|evening gown|dress|dress|ball prom wedding formal long|shoulders:strapless neck:sweetheart sleeve:none length:floor skirt:full body=navy/satin
    pinafore|pinafore|dress|dress|jumper dress overall|shoulders:wide neck:square sleeve:none +patch body=rust/corduroy
    knitdress|knitted dress|dress|dress|jumper sweater dress|neck:high sleeve:long cuff:ribbed waist:none skirt:pencil body=forest/ribbed
    cheongsam|cheongsam|dress|dress|qipao chinese|collar:stand sleeve:cap waist:none skirt:pencil length:midi hem:slit closing:side +piping body=red/satin trim=gold
    kimono|kimono|dress|dress|yukata japanese|neck:wrap fit:loose sleeve:long arm:kimono waist:none skirt:straight length:floor belt:sash body=navy belt=red
    kurta|kurta|top|upper|kurti indian tunic punjabi|collar:stand closing:half sleeve:long arm:straight length:knee hem:split body=mustard
    sherwani|sherwani|coat|upper|achkan indian wedding|collar:stand closing:buttons sleeve:long length:knee hem:split +embroidery body=cream/silk trim=gold closing=gold
    salwar|salwar kameez|dress|upper|shalwar punjabi suit indian pakistani|neck:keyhole sleeve:three length:knee hem:split +embroidery body=teal under=cream trim=gold
    lehenga|lehenga|dress|upper|choli indian wedding skirt|neck:scoop fit:slim sleeve:short length:crop +embroidery body=fuchsia/silk trim=gold
    aodai|áo dài|dress|upper|ao dai vietnamese|collar:stand fit:slim sleeve:long arm:slim length:calf hem:split closing:side body=blush/silk under=white
    abaya|abaya|dress|upper|jilbab burka modest arab|fit:loose sleeve:long arm:wide length:floor closing:open +piping body=black trim=gold
    kaftan|kaftan|dress|upper|caftan djellaba thobe moroccan|fit:loose sleeve:long arm:batwing length:floor neck:keyhole +embroidery body=blue trim=gold
    thobe|thobe|dress|upper|thawb kandura dishdasha galabeya jubba|collar:stand closing:half fit:loose sleeve:long length:floor +chest body=white
    dashiki|dashiki|top|upper|african tunic boubou agbada|fit:oversized neck:keyhole sleeve:elbow arm:wide length:long +embroidery body=orange//aztec(navy,green) trim=navy
    dirndl|dirndl|dress|dress|bavarian tracht oktoberfest|neck:square sleeve:short arm:puff skirt:full length:midi closing:lacing +apron body=forest sleeves=white apron=blush
    hanbok|hanbok|dress|upper|korean jeogori|neck:wrap closing:tie sleeve:long arm:balloon cuff:plain length:crop body=blush/silk under=blue/silk closing=red collar=white
    changshan|tang jacket|jacket|upper|chinese mandarin changshan|collar:stand closing:knots sleeve:long length:hip +slant body=burgundy/silk
    sari|sari|dress|drape|saree indian|shape:sari body=fuchsia/silk trim=gold under=gold
    jumpsuit|jumpsuit|jumpsuit|overall|playsuit romper catsuit|body=forest
    dungarees|dungarees|jumpsuit|overall|overalls bib salopette|waist:bib shoulders:thin neck:square sleeve:none leg:straight +stitches +chest +jeans body=denim/denim metal=gold
    boilersuit|boiler suit|jumpsuit|overall|coverall workwear flight mechanic|collar:shirt closing:zip sleeve:long cuff:button fit:regular waist:natural belt:elastic +chest2 body=navy/canvas
    onesie|onesie|pajamas|overall|sleepsuit costume|hood:hood closing:zip sleeve:long cuff:ribbed fit:loose waist:none leg:wide ends:ribbed body=light_blue/fleece
    skisuit|snowsuit|jumpsuit|overall|ski one piece winter|collar:funnel closing:zip sleeve:long cuff:gathered fit:regular belt:elastic ends:gathered body=red/puffer
    wetsuit|wetsuit|swimwear|overall|surf diving neoprene|collar:stand sleeve:long arm:slim leg:skinny waist:none closing:none body=black sleeves=blue
    cape|cape|coat|drape|cloak|shape:cape closing:clasp body=burgundy/wool
    poncho|poncho|cardigan|drape|ruana serape|shape:poncho +fringe body=rust/knit
    shawl|shawl|scarf|drape|stole pashmina wrap|shape:shawl +fringe body=plum/wool
    toga|draped cloth|dress|drape|toga dhoti ihram wrap|shape:toga body=white/linen
    sneakers|sneakers|sneakers|shoe|trainers tennis shoes|cover:sneaker sole:rubber fasten:laces body=white
    runners|running shoes|sneakers|shoe|trainers sports gym|cover:sporty sole:chunky fasten:laces +stripe body=teal/mesh trim=white
    hightops|high-tops|sneakers|shoe|high sneakers basketball canvas|cover:sneaker shaft:ankle sole:rubber fasten:laces +toecap body=red/canvas toe=cream
    slipons|slip-ons|sneakers|shoe|skate canvas|cover:sneaker sole:rubber fasten:elastic body=black/canvas//checks
    footballboots|football boots|sneakers|shoe|soccer cleats studs|cover:sporty sole:lug fasten:laces +stripe body=orange trim=black
    oxfords|lace-up shoes|shoes|shoe|oxford derby brogue dress leather|sole:thin heel:low fasten:laces +toecap body=brown/leather
    loafers|loafers|shoes|shoe|moccasins penny slip on|cover:closed heel:low fasten:tassel body=burgundy/leather
    ballet|ballet flats|shoes|shoe|ballerinas pumps flat|cover:open fasten:bow body=black
    maryjanes|mary janes|shoes|shoe|strap school|cover:open heel:low fasten:strap body=black/leather
    boatshoes|boat shoes|shoes|shoe|deck moccasin|fasten:laces sole:rubber +stitches body=camel/leather
    espadrilles|espadrilles|shoes|shoe|rope summer|cover:open sole:rope body=navy/canvas
    clogs|clogs|shoes|shoe|mules wooden|cover:clog sole:cork heel:low +studs body=brown/leather
    heels|heels|heels|shoe|pumps stiletto court shoes high|cover:open toe:pointed heel:thin body=black
    wedges|wedges|heels|shoe|platform summer|cover:straps heel:wedge sole:rope toe:open fasten:ankle body=camel
    chelsea|chelsea boots|boots|shoe|ankle|shaft:ankle heel:low fasten:elastic +pullon body=brown/leather
    laceboots|lace-up boots|boots|shoe|combat work military|shaft:high heel:low sole:lug fasten:laces +pullon body=black/leather
    hiking|hiking boots|boots|shoe|walking mountain trekking|shaft:ankle sole:lug fasten:laces +toecap body=camel/suede
    tallboots|tall boots|boots|shoe|riding knee high long|shaft:knee heel:low fasten:zip body=black/leather
    cowboyboots|cowboy boots|boots|shoe|western|shaft:calf toe:pointed heel:block +stitches +pullon body=camel/leather
    wellies|rubber boots|boots|shoe|wellingtons rain gum|shaft:calf sole:lug +pullon body=green/leather
    snowboots|snow boots|boots|shoe|winter warm|shaft:high sole:lug fasten:laces +furlined body=grey
    sandals|sandals|sandals|shoe|summer|cover:straps sole:cork toe:open fasten:buckle body=brown/leather
    slides|slides|sandals|shoe|pool sliders|cover:slide sole:chunky toe:open body=navy
    flipflops|flip-flops|sandals|shoe|thongs beach|cover:thong toe:open body=teal
    slippers|slippers|slippers|shoe|house|cover:backless sole:rubber +furlined body=grey/fleece
    cap|cap|cap|hat|baseball trucker|shape:cap body=green
    buckethat|bucket hat|hat|hat|fisherman|shape:bucket body=beige/canvas
    fedora|hat|hat|hat|fedora trilby felt|shape:fedora +bandribbon body=sand/wool
    sunhat|sun hat|hat|hat|wide brim beach floppy straw|shape:sun +bandribbon body=sand/straw
    boater|straw hat|hat|hat|boater panama|shape:boater +bandribbon body=butter/straw band=navy
    cowboyhat|cowboy hat|hat|hat|western stetson|shape:cowboy +bandribbon body=brown/suede
    ricehat|pointed hat|hat|hat|nón lá rice conical asian|shape:straw body=butter/straw
    tophat|top hat|hat|hat|cylinder magician|shape:tophat +bandribbon body=black
    helmet|helmet|hat|hat|bike cycling ski|shape:helmet body=red
    beanie|beanie|beanie|hat|knitted winter pompom bobble tuque|shape:beanie +pompom body=olive/ribbed
    beret|beret|beanie|hat|french|shape:beret body=red/wool
    flatcap|flat cap|cap|hat|newsboy baker|shape:flat body=grey/tweed
    visor|sun visor|cap|hat|tennis golf|shape:visor body=white
    earflaps|winter hat|beanie|hat|ushanka trapper ear flaps|shape:earflaps body=brown lining=cream
    kippah|small cap|hat|hat|kippah kufi taqiyah skullcap yarmulke topi|shape:small body=navy
    turban|turban|hat|hat|dastar pagri headwrap gele|shape:turban body=orange
    headband|headband|other|hat|hairband sweatband|shape:headband body=pink
    hairbow|hair bow|other|hat|scrunchie ribbon clip|shape:hairbow body=red/satin
    earmuffs|ear muffs|other|hat|winter warm|shape:earmuffs body=blush/fur
    hijab|hijab|scarf|scarf|headscarf shayla khimar veil|shape:hijab body=lilac
    scarf|scarf|scarf|scarf|winter knitted|shape:wraps +fringe body=rust/knit
    snood|loop scarf|scarf|scarf|snood infinity neck warmer|shape:loop body=grey/knit
    silkscarf|silk scarf|scarf|scarf|square foulard|shape:square body=cream/silk//bigflowers trim=red
    neckerchief|neckerchief|scarf|scarf|bandana|shape:neckerchief body=red//dots(white)
    gloves|gloves|gloves|glove|winter leather|body=black
    mittens|mittens|gloves|glove|winter knitted|shape:mittens body=red/knit
    fingerless|fingerless gloves|gloves|glove|wrist warmers|shape:fingerless body=grey/knit
    belt|belt|belt|belt|leather|body=brown/leather
    braces|braces|belt|belt|suspenders|shape:braces body=burgundy
    shoulderbag|shoulder bag|bag|bag|handbag purse|body=chocolate/leather
    tote|tote bag|bag|bag|shopper canvas shopping|shape:tote handle:two shut:open body=cream/canvas
    crossbody|crossbody bag|bag|bag|camera small|shape:crossbody shut:zip body=rust/leather
    clutch|clutch|bag|bag|evening envelope|shape:clutch handle:none shut:flap body=gold/satin
    bucketbag|bucket bag|bag|bag|drawstring|shape:bucket shut:open +tassel body=camel/leather
    satchel|satchel|bag|bag|briefcase work messenger laptop|shape:satchel handle:short shut:buckles body=brown/leather
    basket|basket bag|bag|bag|straw beach market|shape:basket handle:two shut:open body=sand/straw
    beltbag|waist bag|bag|bag|bum bag fanny pack belt|shape:waist shut:zip handle:none body=black
    purse|wallet|bag|bag|coin purse card holder|shape:purse handle:none shut:clasp body=burgundy/leather
    backpack|backpack|backpack|bag|rucksack school|shape:backpack shut:zip handle:short +pocket body=mustard
    sportsbag|sports bag|bag|bag|duffel gym weekend travel|shape:sports shut:zip handle:two body=navy
    gymsack|drawstring bag|backpack|bag|gym sack|shape:drawstring shut:open handle:none body=red
    suitcase|suitcase|bag|bag|luggage trolley travel|shape:suitcase handle:short shut:zip body=teal
    tie|tie|tie|tie|necktie|body=burgundy/silk
    bowtie|bow tie|tie|tie|formal|shape:bow body=black/satin
    pocketsquare|pocket square|tie|tie|handkerchief|shape:square body=white/silk
    glasses|glasses|glasses|glasses|spectacles reading|body=black lens=silver
    sunglasses|sunglasses|glasses|glasses|shades|shape:aviator body=gold lens=charcoal
    necklace|necklace|jewelry|jewelry|pendant chain|shape:pendant body=gold gem=teal
    pearls|pearls|jewelry|jewelry|necklace|shape:pearls body=cream
    choker|choker|jewelry|jewelry|necklace collar|shape:choker body=black gem=silver
    earrings|earrings|jewelry|jewelry|hoops studs|shape:hoops body=gold
    ring|ring|jewelry|jewelry|wedding engagement|shape:ring body=gold gem=light_blue
    bracelet|bracelet|jewelry|jewelry|bangle anklet charm|shape:bracelet body=silver
    brooch|brooch|jewelry|jewelry|pin badge|shape:brooch body=gold gem=red
    cufflinks|cufflinks|jewelry|jewelry|formal shirt|shape:cufflinks body=silver gem=navy
    hairclip|hair clip|jewelry|jewelry|barrette pin claw|shape:hairclip body=gold
    watch|watch|watch|watch|wristwatch|metal=silver straps=brown/leather face=white
    briefs|briefs|underwear|brief|knickers panties underpants slip|body=white
    boxers|boxers|underwear|brief|trunks boxer shorts|shape:trunk body=navy
    bra|bra|bra|bra|bralette lingerie|body=black
    sportsbra|sports bra|bra|bra|gym running crop|shape:sport body=plum
    socks|socks|socks|sock|ankle|body=white
    tights|tights|tights|trousers|stockings pantyhose nylons|leg:skinny top:high closing:none ends:feet body=black/sheer
    pajamas|pajamas|pajamas|upper|pyjamas sleepwear nightwear pjs|collar:camp fit:loose sleeve:long closing:buttons +chest +piping body=light_blue trim=white
    nightdress|nightdress|pajamas|dress|nightgown sleep shirt nightie|fit:loose waist:none skirt:straight length:knee sleeve:short neck:scoop body=blush
    swimsuit|swimsuit|swimwear|upper|bathing suit one piece|shoulders:thin neck:scoop sleeve:none hem:legs fit:slim body=teal
    bikini|bikini|swimwear|bra|two piece bathing beach|shape:bikini body=orange
    towel|towel|other|fold|beach bath|shape:towel body=light_blue/fleece//stripes(white)
    umbrella|umbrella|other|fold|rain parasol|shape:umbrella body=red
    other|something else|other|fold|thing|body=sage
    """
}

extension Design {
    /// Reads "neck:v +fringe body=red/knit/stripes(navy,cream)*1.5@45 !text(10)" and gives back what it didn't understand.
    /// The forms and the list of a hundred pieces are written this way.
    public mutating func read(_ text: String, family f: Family? = nil) -> [String] {
        let f = f ?? family; var wrong: [String] = []
        func tint(_ s: Substring) -> Tint? { s.hasPrefix("#") ? Tint(String(s)) : Tint.palette.first { $0.name == s.replacing("_", with: " ") }?.tint }
        for w in text.split(separator: " ") {
            if w.hasPrefix("+"), let e = Extra(rawValue: String(w.dropFirst())) { set(e, true) }
            else if w.hasPrefix("-"), let e = Extra(rawValue: String(w.dropFirst())) { set(e, false) }
            else if w.hasPrefix("!") {
                let ink = (paints["body"]?.color.lightness ?? 90) > 60 ? Tint.named("black") : Tint.named("white")
                if w.hasPrefix("!text("), w.hasSuffix(")") { let t = String(w.dropFirst(6).dropLast()); let small = t.count == 1 && self[.closing] != "none"; prints.append(Print(.text(t, .sport), color: ink, x: small ? 12 : 0, y: small ? 26 : t.count > 2 ? 30 : 34, size: small ? 11 : t.count > 2 ? 10 : 20)) }
                else if let m = Motif(rawValue: String(w.dropFirst())) { prints.append(Print(.shape(m), color: .named("red"), y: f == .bag ? 5 : 32, size: f == .bag ? 10 : 16)) } else { wrong.append(String(w)) }
            }
            else if let i = w.firstIndex(of: "="), let part = Part(rawValue: String(w[..<i])) {
                let bits = w[w.index(after: i)...].split(separator: "/", omittingEmptySubsequences: false); guard let c = tint(bits[0]) else { wrong.append(String(w)); continue }
                var p = Paint(c)
                for b in bits.dropFirst() where !b.isEmpty {
                    if let x = Fabric(rawValue: String(b)) { p.fabric = x; continue }
                    var rest = b
                    if let a = rest.lastIndex(of: "@"), let v = Double(rest[rest.index(after: a)...]) { p.angle = v; rest = rest[..<a] }
                    if let a = rest.lastIndex(of: "*"), let v = Double(rest[rest.index(after: a)...]) { p.size = v; rest = rest[..<a] }
                    if let a = rest.firstIndex(of: "("), rest.hasSuffix(")") { let all = rest[rest.index(after: a)...].dropLast().split(separator: ",").map(tint); if all.contains(where: { $0 == nil }) { wrong.append(String(w)) }; p.more = all.compactMap { $0 }; rest = rest[..<a] }
                    if let x = Weave(rawValue: String(rest)) { p.weave = x } else { wrong.append(String(b)) }
                }
                paints[part.rawValue] = p
            }
            else if let i = w.firstIndex(of: ":"), let t = Trait(rawValue: String(w[..<i])), case let o = String(w[w.index(after: i)...]), t.options(for: f).contains(where: { $0.id == o }) { choices[t.rawValue] = o }
            else { wrong.append(String(w)) }
        }
        return wrong
    }

    public var name: String { Form.named(form)?.name ?? "something else" }
    /// The paint of the piece itself.
    public var paint: Paint { get { paints["body"] ?? Paint(.named("sage")) } set { paints["body"] = newValue } }
    /// What a part is painted with, chosen or not. Watches have no main part, so theirs is the metal.
    public func paint(_ p: Part) -> Paint {
        if let own = paints[p.rawValue] { return own }
        func only(_ t: Tint, _ f: Fabric = .plain) -> Paint { Paint(t, f) }
        let main = paint, dark = main.color.mixed(with: Tint(hex: 0x2A1A14), 0.34), leather = Tint.named("chocolate")
        switch p {
        case .body, .sleeves, .hood, .pockets, .below, .collar, .flap, .brim: return main
        case .under: return family == .drape ? only(main.color.mixed(with: .named("cream"), 0.4)) : main
        case .cuffs, .hem: return main
        case .lining: return only(dark)
        case .closing: return only(Self.deeper(main.color))
        case .belt: return self[.belt] == "leather" ? only(leather, .leather) : self[.belt] == "rope" ? only(.named("sand")) : self[.belt] == "chain" ? only(.named("gold")) : main
        // Lace is made in white, or in something close to the fabric.
        case .trim: return has(.lace) && !has(.piping) && !has(.embroidery) ? only(main.color.lightness > 80 ? main.color : main.color.lightness < 30 ? main.color : main.color.mixed(with: .named("cream"), 0.75)) : only(main.color.lightness > 75 ? .named("navy") : .named("cream"))
        case .elbows: return only(leather, .suede)
        case .apron: return only(.named("cream"))
        case .toe: return self[.cover] == "sneaker" ? only(.named("cream")) : main
        case .counter: return main
        case .sole: switch self[.sole] { case "thin": return only(Tint(hex: 0x3A2A22)); case "lug": return only(Tint(hex: 0x3A2F2A)); case "cork": return only(Tint(hex: 0xC09A6B)); case "rope": return only(Tint(hex: 0xD8BE8E)); default: return only(Tint(hex: 0xF3EAD8)) }
        case .heel: return ["thin", "high"].contains(self[.heel]) ? only(main.color) : paint(.sole)
        case .laces: return only(["sneaker", "sporty"].contains(self[.cover]) && main.color.lightness < 85 ? Tint(hex: 0xF3EAD8) : dark)
        case .straps: return family == .watch ? only(self[.handle] == "strap" ? leather : paint(.metal).color, self[.handle] == "strap" ? .leather : .plain) : self[.handle] == "chain" ? only(paint(.metal).color) : Paint(main.color, main.fabric)
        case .metal: return only(family == .watch ? .named("silver") : Tint(hex: 0xCDB26C))
        case .gem: return only(.named("teal")); case .lens: return only(.named("silver")); case .face: return only(.named("white"))
        case .band: return only(main.color.lightness < 35 ? .named("cream") : Self.deeper(main.color)); case .pompom: return only(main.color)
        }
    }
    static func deeper(_ t: Tint) -> Tint { t.lightness < 30 ? t.mixed(with: Tint(hex: 0xF3E6D0), 0.4) : t.mixed(with: Tint(hex: 0x35201A), t.lightness > 82 ? 0.46 : 0.5) }

    /// What a piece from before the editor becomes when somebody starts to change it: the same thing, as near as it goes.
    public init(from p: Piece) {
        if let d = p.design { self = d; return }
        var form = Form.usual(for: p.type).id
        let c = p.cut.fitted(to: p.type)
        switch (p.type, c.front) {
        case (.sweatshirt, .hood), (.sweatshirt, .zip): form = "hoodie"
        case (.jacket, .buttons): form = "trucker"; case (.jacket, .hood): form = "windbreaker"
        case (.vest, .buttons): form = "waistcoat"; case (.coat, .hood): form = "duffle"
        case (.boots, _) where c.length != .short: form = "tallboots"
        default: break
        }
        self = Form.named(form)!.design
        let f = family; func put(_ t: Trait, _ v: String?) { if let v, t.options(for: f).contains(where: { $0.id == v }) { self[t] = v } }
        put(.sleeve, c.sleeve.map { ["none": "none", "short": "short", "elbow": "elbow", "long": "long"][$0.rawValue]! })
        if let n = c.neck { switch n { case .crew: put(.neck, "round"); case .straps: put(.shoulders, "thin"); put(.neck, "scoop"); put(.sleeve, "none"); default: put(.neck, n.rawValue) } }
        if let l = c.length {
            switch f {
            case .upper: put(.length, p.type.group == .layers && p.type != .cardigan ? [.jacket: ["crop", "waist", "long", "long"], .raincoat: ["long", "long", "thigh", "calf"], .coat: ["long", "thigh", "knee", "calf"]][p.type]?[Length.allCases.firstIndex(of: l)!] : l == .short ? "waist" : l == .long ? "long" : "hip")
            case .dress, .skirt: put(.length, ["mini", "knee", "midi", "maxi"][Length.allCases.firstIndex(of: l)!])
            case .trousers, .overall: put(.length, p.type == .shorts ? (l == .short ? "short" : "knee") : l == .regular ? "cropped" : "long")
            case .shoe: put(.shaft, l == .short ? "ankle" : l == .regular ? "calf" : "knee")
            case .sock: put(.length, l == .short ? "low" : l == .regular ? "calf" : "knee")
            default: break
            }
        }
        if let x = c.fit { switch f { case .trousers, .overall: put(.leg, x.rawValue); case .skirt, .dress: put(.skirt, x == .flared ? "aline" : x == .straight ? "pencil" : "pleated"); if p.type == .dress, x == .straight { put(.waist, "none"); put(.skirt, "straight") }; default: break } }
        if p.type == .sweatshirt, c.front == .zip { put(.closing, "zip") }
        if [.blazer, .coat].contains(p.type), c.front == .double { put(.closing, "double") }
        if p.type == .cardigan, c.front == .plain { put(.closing, "none") }
        if [.tshirt, .shirt].contains(p.type), c.front == .pocket { set(.chest, true) }
        let weave: Weave = switch p.pattern { case .plain, .knit: .plain; case .stripes: .stripes; case .pinstripes: .pinstripes; case .checks: .gingham; case .dots: .dots; case .flowers: .flowers; case .blocks: .halves; case .animal: .leopard }
        // What had a color of its own keeps it, and the rest follows the piece as before.
        paint = Paint(p.color, p.pattern == .knit ? .cable : paint.fabric, weave, more: p.pattern == .plain || p.pattern == .knit ? [] : [p.second])
        // What the first drawings had as a matter of course, so that changing one thing doesn't change others.
        let alike = p.second.distance(to: p.color) < 18
        switch p.type {
        case .watch: paints["metal"] = Paint(p.color); paints["straps"] = alike ? Paint(Tint(hex: 0x8A5A38), .leather) : Paint(p.second)
        case .jewelry: if !alike { paints["gem"] = Paint(p.second) }
        case .hat: if !alike { paints["band"] = Paint(p.second) }
        case .glasses: _ = read("shape:round"); paints["lens"] = Paint(Tint(hex: 0x97A08F))
        case .tights: paint.fabric = .plain
        case .polo: self[.cuff] = "plain"
        case .top: self[.fit] = "regular"; if self[.shoulders] != "thin" { self[.collar] = "fine" }
        case .joggers: if c.fit == nil { self[.leg] = "straight" }; self[.ends] = "turned"
        case .jumpsuit: self[.belt] = "tie"
        case .slippers: set(.furlined, false)
        default: break
        }
        if p.type == .pajamas { paints["under"] = paint; if c.sleeve == .short { self[.sleeve] = "short" } }
    }

    /// The nearest thing an older version can draw, kept beside it. It also decides shelves, washing and colors to look for.
    var old: (type: Kind, cut: Cut, pattern: Pattern, colors: [Tint]) {
        let k = Form.named(form)?.kind ?? .other; var c = k.usualCut
        let sleeve = self[.sleeve], neck = self[.neck], length = self[.length]
        c.sleeve = sleeve == "none" ? Sleeve.none : ["cap", "short"].contains(sleeve) ? .short : ["elbow", "three"].contains(sleeve) ? .elbow : .long
        c.neck = ["thin", "halter", "strapless", "off", "one"].contains(self[.shoulders]) ? .straps : ["shallow", "v", "deep", "wrap", "keyhole"].contains(neck) ? .v : ["high", "mock"].contains(neck) ? .high : ["wide", "scoop", "sweetheart", "cowl"].contains(neck) ? .scoop : neck == "square" ? .square : .crew
        c.length = ["ribs", "crop", "waist", "mini", "micro", "short", "low"].contains(length) ? .short : ["maxi", "floor", "extra"].contains(length) ? .full : ["long", "midi", "thigh", "calf"].contains(length) ? .long : .regular
        switch k {
        case .coat, .raincoat: c.length = ["calf", "floor"].contains(length) ? .full : length == "knee" || k == .raincoat && length == "thigh" ? .long : .regular
        case .jacket: c.length = ["ribs", "crop"].contains(length) ? .short : ["waist", "hip"].contains(length) ? .regular : .long
        case .socks: c.length = ["low", "ankle"].contains(length) ? .short : length == "knee" ? .long : .regular
        default: break
        }
        if k == .boots { c.length = ["low", "ankle"].contains(self[.shaft]) ? .short : ["high", "calf"].contains(self[.shaft]) ? .regular : .long }
        c.fit = family == .trousers || family == .overall ? ["skinny", "slim", "tapered"].contains(self[.leg]) ? .slim : ["wide", "baggy", "barrel", "harem", "balloon"].contains(self[.leg]) ? .wide : ["flared", "bootcut"].contains(self[.leg]) ? .flared : .straight : ["pleated", "kilt"].contains(self[.skirt]) ? .pleated : ["straight", "pencil", "mermaid"].contains(self[.skirt]) ? .straight : .flared
        let closing = self[.closing]
        c.front = k == .sweatshirt ? (self[.hood] != "none" ? (closing == "zip" ? .zip : .hood) : .plain) : k == .coat && self[.hood] != "none" ? .hood : closing == "double" ? .double : closing.hasSuffix("zip") ? .zip : ["buttons", "snaps"].contains(closing) ? .buttons : has(.chest) || has(.chest2) ? .pocket : .plain
        let main = family == .watch ? paint(.metal) : paint, pattern = main.fabric == .cable ? .knit : main.weave.old
        var colors = [main.color]; if main.weave != .plain { colors.append(main.second()) } else if let x = [Part.gem, .band, .straps, .sleeves].compactMap({ paints[$0.rawValue]?.color }).first, x != main.color { colors.append(x) }
        return (k, c.fitted(to: k), k.patterns.contains(pattern) ? pattern : .plain, colors)
    }
}

extension Piece {
    public init(_ d: Design, name: String? = nil, created: Date = .now) { self.init(.other, name: name, created: created); draw(d) }
    /// Takes a new drawing, and keeps the old description in step with it.
    public mutating func draw(_ d: Design) { design = d; (type, cut, pattern, colors) = d.old }
}
