import Foundation
import Model
import Testing
@testable import Storage

@Suite struct Storing {
    private func file() -> URL { URL.temporaryDirectory.appending(path: "closet-\(UUID())/closet.sqlite") }

    @Test func keepsAndUndoes() async throws {
        let url = file(), store = try Store(url: url), p = Piece(.coat), id = UUID()
        let undo = try await store.apply([.save(p), .putPicture(id, Data([1, 2])), .save(DayLog(day: .today, worn: [.init(piece: p.id)]))])
        #expect(try await Store(url: url).closet().closet.timesWorn(p) == 1); #expect(try await store.picture(id) == Data([1, 2]))
        let redo = try await store.apply(undo); #expect(try await store.closet().closet.pieces.isEmpty); #expect(try await store.picture(id) == nil)
        try await store.apply(redo); #expect(try await store.closet().closet.pieces.map(\.id) == [p.id])
        var q = p; q.name = "new"; let back = try await store.apply([.save(q)]); try await store.apply(back); #expect(try await store.closet().closet.pieces[0].name == nil)
        try await store.apply([.remove(p), .deletePicture(id)]); #expect(try await store.pictureIDs().isEmpty)
    }
    @Test func newerFilesAreLeftAlone() async throws {
        let url = file(); let store = try Store(url: url); try await store.apply([.save(Piece(.hat))]); try Database(path: url.path).run("PRAGMA user_version = 99")
        #expect(throws: StorageError.madeByNewerVersion) { try Store(url: url) }
    }
    @Test func unreadableIsCountedNotLost() async throws {
        let url = file(), store = try Store(url: url); try await store.apply([.save(Piece(.hat)), .put(.piece, UUID(), Data("{}".utf8))])
        let r = try await store.closet(); #expect(r.closet.pieces.count == 1 && r.unreadable == 1)
    }
    @Test func upgradesKeepACopy() async throws {
        let url = file(); try await Store(url: url).apply([.save(Piece(.hat))])
        let next = try Store(url: url, migrations: Store.migrations + [{ try $0.run("CREATE TABLE more (x)") }]); #expect(try await next.closet().closet.pieces.count == 1)
        #expect(FileManager.default.fileExists(atPath: url.deletingPathExtension().appendingPathExtension("before-2.sqlite").path))
    }
}
