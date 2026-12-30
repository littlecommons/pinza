#if DEBUG
import Model
import SwiftUI

/// A made-up closet for pictures and checks. Nobody ever sees it in the real app.
enum Demo {
    static func fill(_ library: Library) async {
        let today = Day.today
        var made = 0
        func piece(_ k: Kind, _ colors: [String], _ change: (inout Piece) -> Void = { _ in }) -> Piece {
            made += 1
            var p = Piece(k, colors: colors.map { Tint.named($0) }, created: today.adding(days: -150).date.addingTimeInterval(Double(made) * 60)); change(&p); return p
        }
        let white = piece(.tshirt, ["white"]) { $0.care.wash = .w40 }, striped = piece(.tshirt, ["cream", "navy"]) { $0.pattern = .stripes; $0.cut.sleeve = .long; $0.name = "breton"; $0.price = 45 }
        let clay = piece(.tshirt, ["terracotta"]), grey = piece(.tshirt, ["grey"])
        let oxford = piece(.shirt, ["light blue"]) { $0.brand = "uniqlo"; $0.size = "m"; $0.price = 40; $0.care = Care(wash: .w40, dry: .line, iron: .medium, bleach: .no); $0.material = "cotton" }, linen = piece(.shirt, ["cream"]) { $0.material = "linen"; $0.seasons = [.summer]; $0.price = 60 }, check = piece(.shirt, ["rust", "navy"]) { $0.pattern = .checks }
        let jumper = piece(.knitwear, ["forest"]) { $0.name = "grandpa's jumper"; $0.isFavorite = true; $0.material = "wool"; $0.care = Care(wash: .hand, dry: .flat, iron: .low, clean: .yes); $0.wornBefore = 60; $0.notes = "the left elbow was mended in march." }, oat = piece(.knitwear, ["beige"])
        let denim = piece(.jacket, ["denim"]), coat = piece(.coat, ["camel"]) { $0.price = 220; $0.seasons = [.autumn, .winter]; $0.care.clean = .yes; $0.care.wash = .no }, rain = piece(.jacket, ["mustard"])
        let jeans = piece(.jeans, ["denim"]) { $0.price = 90; $0.bought = today.adding(days: -300); $0.wornBefore = 40; $0.isFavorite = true }, black = piece(.jeans, ["black"]) { $0.price = 80 }, chinos = piece(.trousers, ["olive"]), skirt = piece(.skirt, ["burgundy"])
        let dress = piece(.dress, ["navy", "cream"]) { $0.pattern = .dots; $0.name = "summer dress" }, green = piece(.dress, ["sage"])
        let sneakers = piece(.sneakers, ["white"]) { $0.price = 85 }, boots = piece(.boots, ["brown"]) { $0.price = 160; $0.wornBefore = 100 }
        let scarf = piece(.scarf, ["mustard", "rust"]) { $0.pattern = .stripes }, cap = piece(.cap, ["navy"]), belt = piece(.belt, ["brown"]), bag = piece(.bag, ["terracotta"])
        let socks = piece(.socks, ["navy"]) { $0.count = 7 }, underwear = piece(.underwear, ["grey"]) { $0.count = 7 }, pyjamas = piece(.pajamas, ["light blue", "white"]) { $0.pattern = .stripes }
        var old = piece(.knitwear, ["burgundy"]); old.gone = Leaving(how: .given, day: today.adding(days: -40), to: "ana")
        var lent = piece(.shirt, ["pink"]); lent.lent = Loan(to: "sam", since: today.adding(days: -9))
        let all = [white, striped, clay, grey, oxford, linen, check, jumper, oat, denim, coat, rain, jeans, black, chinos, skirt, dress, green, sneakers, boots, scarf, cap, belt, bag, socks, underwear, pyjamas, old, lent]
        let looks: [[Piece]] = [[white, jeans, denim, sneakers], [oxford, chinos, belt, boots], [striped, black, sneakers], [jumper, jeans, boots, scarf], [dress, denim, sneakers, bag], [clay, chinos, sneakers], [grey, black, rain, sneakers, cap], [check, jeans, boots], [oat, skirt, boots, coat], [white, black, jumper, boots, coat]]
        var days: [DayLog] = [], washes: [Wash] = []
        for n in (0..<36).reversed() where n % 9 != 5 {
            let day = today.adding(days: -n); if n == 0 { continue }
            let worn = looks[(n * 7 + 3) % looks.count] + [socks, underwear]
            days.append(DayLog(day: day, worn: worn.map { .init(piece: $0.id, at: day.date.addingTimeInterval(-14400)) }, note: n == 4 ? "dinner at ana's, warm for december." : nil))
        }
        func wash(_ ago: Int, _ name: String, _ degrees: Int?, _ p: [Piece], _ method: Wash.Method = .machine, isBack: Bool = true) { let at = today.adding(days: -ago).date; washes.append(Wash(started: at, method: method, degrees: degrees, name: name, entries: p.map { .init(piece: $0.id, back: isBack ? at.addingTimeInterval(30000) : nil) })) }
        for n in stride(from: 33, through: 5, by: -7) { wash(n, "whites", 60, [white, socks, underwear]); wash(n - 1, "colors", 30, [clay, striped, oxford, dress, check, grey]) }
        wash(12, "darks", 30, [jeans, black, chinos]); wash(20, "by hand", nil, [jumper, oat], .hand)
        wash(1, "colors", 30, [clay, striped, dress, green, skirt, socks], isBack: false)
        var trip = Trip(name: "lisbon", from: today.adding(days: 6), to: today.adding(days: 9)); trip.pieces = [white, striped, oxford, jeans, sneakers, denim, socks, underwear].enumerated().map { .init(piece: $1.id, isPacked: $0 % 3 == 1) }; trip.extras = [.init("charger", isPacked: true), .init("toothbrush"), .init("a book")]
        let outfits = [Outfit(name: "work", pieces: [oxford, chinos, belt, boots].map(\.id)), Outfit(pieces: [jumper, jeans, boots, scarf].map(\.id)), Outfit(name: "sunday", pieces: [striped, black, sneakers].map(\.id))]
        _ = await library.change { _ in .init(changed: all as [any Item] + outfits + days + washes + [trip]) }.value
    }
}
#endif
