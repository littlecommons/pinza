import Foundation

public enum ItemKind: String, Codable, CaseIterable, Sendable, Hashable {
    case piece, outfit, day, wash, trip, setup
}

/// Anything the app keeps. Every kind can be changed, deleted, undone, exported and imported.
public protocol Item: Codable, Hashable, Identifiable, Sendable where ID == UUID {
    static var kind: ItemKind { get }
    var id: UUID { get set }
    var created: Date { get set }
    var updated: Date { get set }
}
