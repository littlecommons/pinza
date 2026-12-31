import Model
import SwiftUI

/// Opens the app in a chosen state for pictures and checks, by launch arguments. It only runs in debug builds
/// and keeps its own storage, so nobody's closet is touched.
///   -library name   separate storage; add -fresh to empty it first
///   -demo           fills an empty closet with made-up clothes and five weeks of days
///   -hundred path   fills an empty closet with everything in Kit/pieces.txt, to see a full one
///   -dressed n      wears the outfit n today
///   -tab name       today, closet, wash, diary, settings
///   -section name   clothes, outfits, trips
///   -open name      piece, photo-piece, shelf, day, trip, washed, resting, gone, wears, data, help, privacy; -n which one
///   -sheet name     add, photos, edit, basket, outfit, new-outfit, trip, packing, leave, lend; -n which one
///   -form name      with -sheet add, the editor with this to start from; -recipe "part=color;trait:choice", -area, -side and -part set it up
///   -room 375x637   with -sheet add, the space that is left on the smallest iPhone
///   -photos a,b     files that arrive in the photos page as if they had been chosen
///   -import path    a file for the data page
///   -look dark      light or dark for this start only
///   -ready path     writes an empty file when everything is on the screen
nonisolated enum Rehearsals {
    private static let arguments = ProcessInfo.processInfo.arguments
    static func value(_ name: String) -> String? {
        #if DEBUG
        arguments.firstIndex(of: name).flatMap { arguments.indices.contains($0 + 1) ? arguments[$0 + 1] : nil }
        #else
        nil
        #endif
    }
    static func has(_ name: String) -> Bool {
        #if DEBUG
        arguments.contains(name)
        #else
        false
        #endif
    }

    static var room: CGSize? { let n = (value("-room") ?? "").split(separator: "x").compactMap { Double($0) }; return n.count == 2 ? CGSize(width: n[0], height: n[1]) : nil }

    static var libraryURL: URL {
        var folder = Library.folder
        if let name = value("-library") { folder = folder.appending(path: "rehearsal-\(name)") }
        return folder.appending(path: "library.sqlite")
    }

    static func prepare() { if value("-library") != nil, has("-fresh") { try? FileManager.default.removeItem(at: libraryURL.deletingLastPathComponent()) } }

    @MainActor static func photos(_ take: ([Data]) -> Void) {
        let d = value("-photos")?.split(separator: ",").compactMap { FileManager.default.contents(atPath: String($0)) } ?? []
        if !d.isEmpty { take(d) }
    }

    @MainActor static func run(library: Library, navigator: Navigator, preferences: Preferences) async {
        #if DEBUG
        if has("-demo"), library.closet.pieces.isEmpty { await Demo.fill(library) }
        if let u = value("-hundred"), library.closet.pieces.isEmpty, let all = try? String(contentsOfFile: u, encoding: .utf8) {
            let made = all.split(separator: "\n").filter { !$0.hasPrefix("#") }.compactMap { l -> Piece? in
                let p = l.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }, w = p[1].split(separator: " ", maxSplits: 1).map(String.init); guard var d = Form.named(w[0])?.design else { return nil }
                if w.count > 1 { _ = d.read(w[1]) }; return Piece(d, name: p[0])
            }
            _ = await library.change { _ in .init(changed: made) }.value
        }
        if let n = value("-dressed").flatMap(Int.init), library.closet.outfits.indices.contains(n) { let o = library.closet.outfits[n].pieces; _ = await library.change { $0.wear(o, on: .today) }.value }
        let c = library.closet, n = value("-n").flatMap(Int.init) ?? 0
        func nth<T>(_ a: [T]) -> T? { a.indices.contains(n) ? a[n] : a.first }
        if let t = value("-tab").flatMap(Navigator.Tab.init(rawValue:)) { navigator.tab = t }
        if let s = value("-section").flatMap(ClosetScreen.Section.init(rawValue:)) { navigator.section = s }
        switch value("-open") {
        case "piece": if let p = nth(c.present) { navigator.open(.piece(p.id)) }
        case "photo-piece": if let p = nth(c.present.filter(\.showsPhoto)) { navigator.open(.piece(p.id)) }
        case "shelf": navigator.open(.shelf(Shelf.allCases[n]))
        case "day": navigator.open(.day(navigator.today.adding(days: -n)))
        case "trip": if let t = nth(c.trips) { navigator.open(.trip(t.id)) }
        case "washed": if let w = nth(c.washes) { navigator.open(.wash(w.id)) }
        case "resting": navigator.open(.resting)
        case "gone": navigator.open(.gone)
        case "wears": navigator.open(.wears)
        case "data": navigator.open(.data)
        case "help": navigator.open(.help)
        case "privacy": navigator.open(.privacy)
        default: break
        }
        switch value("-sheet") {
        case "add": navigator.cover = .add
        case "photos": navigator.cover = .photos
        case "edit": if let p = nth(c.present) { navigator.cover = .edit(p) }
        case "basket": navigator.cover = .basket
        case "outfit": if let o = nth(c.outfits) { navigator.cover = .outfit(o) }
        case "new-outfit": navigator.cover = .outfit(nil)
        case "trip": navigator.cover = .trip(nil)
        case "packing": if let t = nth(c.trips) { navigator.cover = .packing(t.id) }
        case "leave": if let p = nth(c.present) { navigator.cover = .leave(p.id) }
        case "lend": if let p = nth(c.present) { navigator.cover = .lend(p.id) }
        default: break
        }
        // Tells the script that takes the picture that everything is on the screen.
        if let p = value("-ready") { try? await Task.sleep(for: .seconds(1.6)); try? Data().write(to: URL(filePath: p)) }
        #endif
    }
}
