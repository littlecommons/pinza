import Drawings
import Exchange
import Model
import OSLog
import Storage
import SwiftUI

/// Everything the person keeps, ready for the screens. Each change goes to the phone's storage first.
@Observable final class Library {
    private(set) var closet = Closet()
    private(set) var isLoaded = false
    /// Why nothing can be saved, when it can't.
    private(set) var trouble: String?
    /// Shown for a moment after something that can be undone.
    var notice: Notice?
    struct Notice: Identifiable { let id = UUID(); var text: String; var undo: [Change] }

    /// What can be undone, the last change at the end. Only while the app is open.
    private(set) var steps: [Notice] = []

    @ObservationIgnored private var store: Store?
    @ObservationIgnored private let pictures = NSCache<NSString, UIImage>()
    /// Changes are applied one after the other, so that two quick touches never work from the same old state.
    @ObservationIgnored private var last: Task<Bool, Never>?
    private let log = Logger(subsystem: "closet", category: "library")

    nonisolated static var folder: URL { URL.applicationSupportDirectory.appending(path: "Closet") }

    func open(at url: URL) async {
        do {
            let store = try await Task.detached { try Store(url: url) }.value
            self.store = store; try await reload()
        } catch StorageError.madeByNewerVersion {
            trouble = "your closet was saved by a newer version of this app. update it to see your clothes. nothing was changed."
        } catch { log.error("storage: \(error)"); trouble = "your closet couldn't be opened. nothing was deleted. restart the phone and try again." }
        isLoaded = true
    }
    private func reload() async throws {
        guard let store else { return }
        let r = try await store.closet(); closet = r.closet
        if r.unreadable > 0 { trouble = "\(Say.count(r.unreadable, "thing")) couldn't be read. nothing was deleted." }
    }

    @discardableResult func apply(_ changes: [Change], saying text: String? = nil, isUndo: Bool = false) async -> Bool {
        guard let store, !changes.isEmpty else { return store != nil }
        do {
            let undo = try await store.apply(changes), r = try await store.closet()
            let step = Notice(text: text ?? "a change to what you wore or wrote", undo: undo)
            withAnimation(.smooth(duration: 0.35)) { closet = r.closet; notice = text == nil ? nil : step; if !isUndo { steps = steps.suffix(29) + [step] } }
            return true
        } catch {
            log.error("saving: \(error)"); withAnimation { notice = Notice(text: "that couldn't be saved. is the phone full?", undo: []) }; return false
        }
    }
    /// Takes back the last change. It waits for its turn like any other change, and always goes from the newest backwards, so nothing newer is overwritten.
    func undoLast() {
        let before = last
        last = Task { () -> Bool in
            _ = await before?.value
            guard let step = steps.last else { return true }
            withAnimation { notice = nil }
            guard await apply(step.undo, isUndo: true) else { return false }
            steps.removeLast(); return true
        }
    }

    /// Works out a change from the closet as it is at that moment, and saves it.
    @discardableResult func change(_ text: String? = nil, pictures new: [UUID: Data] = [:], _ edit: @escaping (Closet) -> Closet.Edit) -> Task<Bool, Never> {
        let before = last
        let t = Task { () -> Bool in
            _ = await before?.value
            var e = edit(closet); guard !e.isEmpty else { return true }
            let now = Date.now
            e.changed = e.changed.map { func touched<T: Item>(_ x: T) -> any Item { var x = x; x.updated = now; return x }; return touched($0) }
            guard var changes = try? e.changed.map(Change.save) else { return false }
            changes += e.removed.map(Change.remove) + new.map { .putPicture($0.key, $0.value) }
            // Pictures that nothing shows any more go away with this change, and come back if it is undone.
            let ids = Set((e.changed + e.removed).map(\.id)), was = closet.pieces.filter { ids.contains($0.id) }.flatMap(\.pictures), kept = Set(e.changed.compactMap { ($0 as? Piece)?.pictures }.flatMap { $0 } + closet.pieces.filter { !ids.contains($0.id) }.flatMap(\.pictures))
            changes += was.filter { !kept.contains($0) }.map { .deletePicture($0) }
            return await apply(changes, saying: text)
        }
        last = t; return t
    }
    func save(_ items: [any Item], pictures: [UUID: Data] = [:], saying text: String? = nil) { change(text, pictures: pictures) { _ in .init(changed: items) } }

    // MARK: The things people do most

    func wear(_ ids: [UUID], on day: Day, saying text: String? = nil) { change(text) { $0.wear(ids, on: day) } }
    func toggleWorn(_ p: Piece, on day: Day) { if closet.log(day)?.pieces.contains(p.id) ?? false { change { $0.unwear([p.id], on: day) } } else { change { $0.wear([p.id], on: day) } } }

    // MARK: Pictures

    func pictureData(_ id: UUID) async -> Data? { try? await store?.picture(id) }
    func known(_ id: UUID, side: CGFloat) -> UIImage? { pictures.object(forKey: "\(id)-\(Self.step(side))" as NSString) }
    /// A picture no larger than it's shown. Sizes go in steps, so that a small change doesn't read it again.
    func picture(_ id: UUID, side: CGFloat) async -> UIImage? {
        if let i = known(id, side: side) { return i }
        guard let d = await pictureData(id) else { return nil }
        let step = Self.step(side), i = await Task.detached { Pictures.image(d, side: step).map { UIImage(cgImage: $0) } }.value
        if let i { pictures.setObject(i, forKey: "\(id)-\(step)" as NSString) }
        return i
    }
    private static func step(_ side: CGFloat) -> Int { for s in [160, 320, 640] where side * 3 <= CGFloat(s) { return s }; return Pictures.side }

    /// Everything in one file, pictures included.
    func parcel() async -> Parcel {
        var p = Parcel(closet: closet)
        for id in closet.pieces.flatMap(\.pictures) { if let d = await pictureData(id) { p.pictures[id] = d } }
        return p
    }
    /// Brings a copy in. The plan is made again here, so that nothing written since the preview is lost.
    func take(_ parcel: Parcel, takingTheirs: Bool) async -> Bool {
        _ = await last?.value
        guard let changes = try? parcel.changes(parcel.plan(into: closet), takingTheirs: takingTheirs) else { return false }
        return await apply(changes, saying: "the copy is in your closet")
    }
    /// What was written before for a detail, the most used first.
    func known(_ key: KeyPath<Piece, String?>) -> [String] {
        Dictionary(grouping: closet.pieces.compactMap { $0[keyPath: key] }.filter { !$0.isEmpty }, by: { $0 }).sorted { ($0.value.count, $1.key) > ($1.value.count, $0.key) }.map(\.key)
    }
    var currency: String { closet.setup.currency ?? Locale.current.currency?.identifier ?? "EUR" }
}

/// Small choices that belong to the phone, not to the closet.
@Observable final class Preferences {
    enum Look: String, CaseIterable { case system, light, dark
        var name: String { self == .system ? "like the phone" : rawValue }
        var scheme: ColorScheme? { switch self { case .system: nil; case .light: .light; case .dark: .dark } } }
    var look: Look { didSet { UserDefaults.standard.set(look.rawValue, forKey: "look") } }
    init() { look = Look(rawValue: Rehearsals.value("-look") ?? UserDefaults.standard.string(forKey: "look") ?? "") ?? .system }
}
