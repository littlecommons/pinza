import Foundation
import SQLite3

public enum StorageError: Error, Equatable, Sendable {
    /// The file was written by a newer version of the app. It is left alone.
    case madeByNewerVersion
    case sqlite(code: Int32, message: String)
}

/// A thin, safe layer over the SQLite that comes with the system.
final class Database {
    private var handle: OpaquePointer?

    init(path: String) throws {
        guard sqlite3_open_v2(path, &handle, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK else {
            defer { sqlite3_close_v2(handle) }
            throw error()
        }
        try run("PRAGMA journal_mode = WAL"); try run("PRAGMA synchronous = FULL")
        sqlite3_busy_timeout(handle, 3000)
    }
    deinit { sqlite3_close_v2(handle) }

    enum Value { case text(String), blob(Data), real(Double), null }

    private func error() -> StorageError { .sqlite(code: sqlite3_errcode(handle), message: String(cString: sqlite3_errmsg(handle))) }

    @discardableResult
    func run<T>(_ sql: String, _ values: [Value] = [], row: (OpaquePointer) throws -> T) throws -> [T] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(handle, sql, -1, &statement, nil) == SQLITE_OK, let statement else { throw error() }
        defer { sqlite3_finalize(statement) }
        let copy = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        for (i, value) in values.enumerated() {
            let n = Int32(i + 1)
            let code = switch value {
            case .text(let s): sqlite3_bind_text(statement, n, s, -1, copy)
            case .blob(let d): d.withUnsafeBytes { sqlite3_bind_blob64(statement, n, $0.baseAddress, UInt64($0.count), copy) }
            case .real(let r): sqlite3_bind_double(statement, n, r)
            case .null: sqlite3_bind_null(statement, n)
            }
            guard code == SQLITE_OK else { throw error() }
        }
        var rows: [T] = []
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_ROW: rows.append(try row(statement))
            case SQLITE_DONE: return rows
            default: throw error()
            }
        }
    }
    func run(_ sql: String, _ values: [Value] = []) throws { try run(sql, values) { _ in } }

    static func text(_ row: OpaquePointer, _ i: Int32) -> String { sqlite3_column_text(row, i).map { String(cString: $0) } ?? "" }
    static func blob(_ row: OpaquePointer, _ i: Int32) -> Data {
        guard let bytes = sqlite3_column_blob(row, i) else { return Data() }
        return Data(bytes: bytes, count: Int(sqlite3_column_bytes(row, i)))
    }

    var version: Int {
        get throws { try run("PRAGMA user_version") { Int(sqlite3_column_int($0, 0)) }.first ?? 0 }
    }

    /// All of it happens or none of it does.
    func transaction<T>(_ work: () throws -> T) throws -> T {
        try run("BEGIN IMMEDIATE")
        do { let result = try work(); try run("COMMIT"); return result } catch { try? run("ROLLBACK"); throw error }
    }
}
