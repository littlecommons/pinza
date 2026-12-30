import Foundation
import Model

/// One change to what is stored. Applying changes gives back the changes that undo them.
public enum Change: Sendable, Equatable {
    case put(ItemKind, UUID, Data)
    case delete(ItemKind, UUID)
    case putPicture(UUID, Data)
    case deletePicture(UUID)

    public static func save(_ item: any Item) throws -> Change { .put(type(of: item).kind, item.id, try JSON.encoder().encode(item)) }
    public static func remove(_ item: any Item) -> Change { .delete(type(of: item).kind, item.id) }
}

/// Everything the app keeps, in one file on the phone.
///
/// Each item is one JSON document, in the same shape as an exported file. SQLite gives all-or-nothing
/// writes, so an import or a deletion that touches many items can't stop halfway.
public actor Store {
    /// Each entry brings the file from one version to the next. Never edit one that has shipped: add another.
    static let migrations: [@Sendable (Database) throws -> Void] = [
        { db in
            try db.run("CREATE TABLE items (kind TEXT NOT NULL, id TEXT NOT NULL, json BLOB NOT NULL, PRIMARY KEY (kind, id)) WITHOUT ROWID")
            try db.run("CREATE TABLE pictures (id TEXT PRIMARY KEY, data BLOB NOT NULL)")
            try db.run("CREATE TABLE facts (key TEXT PRIMARY KEY, value BLOB NOT NULL)")
        },
    ]

    private let db: Database

    public init(url: URL) throws { try self.init(url: url, migrations: Self.migrations) }

    init(url: URL, migrations: [@Sendable (Database) throws -> Void]) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let isNew = !FileManager.default.fileExists(atPath: url.path)
        let db = try Database(path: url.path)
        let version = try db.version
        guard version <= migrations.count else { throw StorageError.madeByNewerVersion }
        if version < migrations.count {
            if !isNew, version > 0 {
                // A copy from just before the upgrade, in case something goes wrong with it.
                let copy = url.deletingPathExtension().appendingPathExtension("before-\(migrations.count).sqlite")
                try? FileManager.default.removeItem(at: copy)
                try db.run("VACUUM INTO ?", [.text(copy.path)])
            }
            try db.transaction {
                for step in migrations[version...] { try step(db) }
                try db.run("PRAGMA user_version = \(migrations.count)")
            }
        }
        self.db = db
    }

    /// Items that can't be read are counted, never dropped from the file.
    public func all<T: Item>(_ type: T.Type) throws -> (items: [T], unreadable: Int) {
        let decoder = JSON.decoder()
        let rows = try db.run("SELECT json FROM items WHERE kind = ?", [.text(T.kind.rawValue)]) { Database.blob($0, 0) }
        let items = rows.compactMap { try? decoder.decode(T.self, from: $0) }
        return (items, rows.count - items.count)
    }

    /// The whole closet, and how many items in it couldn't be read.
    public func closet() throws -> (closet: Closet, unreadable: Int) {
        let p = try all(Piece.self), o = try all(Outfit.self), d = try all(DayLog.self), w = try all(Wash.self), t = try all(Trip.self), s = try all(Setup.self)
        let c = Closet(pieces: p.items.sorted { ($0.created, $0.id.uuidString) < ($1.created, $1.id.uuidString) }, outfits: o.items.sorted { $0.created < $1.created }, days: d.items.sorted { $0.day < $1.day },
                       washes: w.items.sorted { $0.started < $1.started }, trips: t.items.sorted { $0.created > $1.created }, setup: s.items.first ?? Setup())
        return (c, p.unreadable + o.unreadable + d.unreadable + w.unreadable + t.unreadable + s.unreadable)
    }

    private func json(_ kind: ItemKind, _ id: UUID) throws -> Data? {
        try db.run("SELECT json FROM items WHERE kind = ? AND id = ?", [.text(kind.rawValue), .text(id.uuidString)]) { Database.blob($0, 0) }.first
    }
    public func picture(_ id: UUID) throws -> Data? {
        try db.run("SELECT data FROM pictures WHERE id = ?", [.text(id.uuidString)]) { Database.blob($0, 0) }.first
    }
    public func pictureIDs() throws -> Set<UUID> { Set(try db.run("SELECT id FROM pictures") { Database.text($0, 0) }.compactMap(UUID.init(uuidString:))) }

    /// Applies all the changes or none, and returns what undoes them.
    @discardableResult
    public func apply(_ changes: [Change]) throws -> [Change] {
        try db.transaction {
            var undo: [Change] = []
            for change in changes {
                switch change {
                case .put(let kind, let id, let data):
                    undo.append(try json(kind, id).map { .put(kind, id, $0) } ?? .delete(kind, id))
                    try db.run("INSERT OR REPLACE INTO items VALUES (?, ?, ?)", [.text(kind.rawValue), .text(id.uuidString), .blob(data)])
                case .delete(let kind, let id):
                    if let old = try json(kind, id) { undo.append(.put(kind, id, old)) }
                    try db.run("DELETE FROM items WHERE kind = ? AND id = ?", [.text(kind.rawValue), .text(id.uuidString)])
                case .putPicture(let id, let data):
                    undo.append(try picture(id).map { .putPicture(id, $0) } ?? .deletePicture(id))
                    try db.run("INSERT OR REPLACE INTO pictures VALUES (?, ?)", [.text(id.uuidString), .blob(data)])
                case .deletePicture(let id):
                    if let old = try picture(id) { undo.append(.putPicture(id, old)) }
                    try db.run("DELETE FROM pictures WHERE id = ?", [.text(id.uuidString)])
                }
            }
            return undo.reversed()
        }
    }
}
