import Compression
import Foundation

public enum ZipError: Error, Equatable, Sendable { case notAZip, damaged, tooBig, unsupported }

/// Just enough zip to put a JSON file and pictures in one file, and to read one back safely.
/// Nothing in it is ever written to disk under the name it carries.
public enum Zip {
    static let limit = 600 * 1024 * 1024

    public static func make(_ files: [(name: String, data: Data)]) throws -> Data {
        var out = Data(), directory = Data()
        for file in files {
            let name = Data(file.name.utf8), crc = crc32(file.data)
            let isPicture = file.name.hasPrefix("pictures/")
            let packed = isPicture ? nil : (try? (file.data as NSData).compressed(using: .zlib)) as Data?
            let body = packed.map { $0.count < file.data.count ? $0 : file.data } ?? file.data, method: UInt16 = body.count < file.data.count ? 8 : 0
            guard out.count + body.count < limit else { throw ZipError.tooBig }
            // Names are UTF-8. The date is fixed, so the same items always make the same file.
            var common = Data(); common.put(20 as UInt16); common.put(0x0800 as UInt16); common.put(method); common.put(0 as UInt16); common.put(0x5C21 as UInt16)
            common.put(crc); common.put(UInt32(body.count)); common.put(UInt32(file.data.count)); common.put(UInt16(name.count)); common.put(0 as UInt16)
            let offset = UInt32(out.count)
            out.put(0x04034B50 as UInt32); out += common; out += name; out += body
            directory.put(0x02014B50 as UInt32); directory.put(20 as UInt16); directory += common
            directory.put(0 as UInt16); directory.put(0 as UInt16); directory.put(0 as UInt16); directory.put(0 as UInt32); directory.put(offset); directory += name
        }
        let start = UInt32(out.count); out += directory
        out.put(0x06054B50 as UInt32); out.put(0 as UInt16); out.put(0 as UInt16); out.put(UInt16(files.count)); out.put(UInt16(files.count)); out.put(UInt32(directory.count)); out.put(start); out.put(0 as UInt16)
        return out
    }

    public static func isZip(_ data: Data) -> Bool { data.starts(with: [0x50, 0x4B, 0x03, 0x04]) }

    public static func read(_ data: Data) throws -> [String: Data] {
        guard isZip(data) else { throw ZipError.notAZip }
        let b = [UInt8](data)
        guard b.count >= 22 else { throw ZipError.damaged }
        // The end record is last, before a comment of up to 65535 bytes.
        guard let end = stride(from: b.count - 22, through: max(b.count - 22 - 65535, 0), by: -1).first(where: { b.u32($0) == 0x06054B50 }),
              let count = b.u16(end + 10), let start = b.u32(end + 16) else { throw ZipError.damaged }
        var at = Int(start), files: [String: Data] = [:], total = 0
        for _ in 0..<count {
            guard b.u32(at) == 0x02014B50, let flags = b.u16(at + 8), let method = b.u16(at + 10), let crc = b.u32(at + 16), let packed = b.u32(at + 20), let size = b.u32(at + 24),
                  let nameLength = b.u16(at + 28), let extra = b.u16(at + 30), let comment = b.u16(at + 32), let offset = b.u32(at + 42),
                  at + 46 + Int(nameLength) <= b.count else { throw ZipError.damaged }
            let name = String(decoding: b[(at + 46)..<(at + 46 + Int(nameLength))], as: UTF8.self)
            at += 46 + Int(nameLength) + Int(extra) + Int(comment)
            if name.hasSuffix("/") || name.hasPrefix("__MACOSX") { continue }
            guard flags & 1 == 0, method == 0 || method == 8 else { throw ZipError.unsupported }
            total += Int(size)
            guard total <= limit else { throw ZipError.tooBig }
            let local = Int(offset)
            guard b.u32(local) == 0x04034B50, let n = b.u16(local + 26), let e = b.u16(local + 28) else { throw ZipError.damaged }
            let from = local + 30 + Int(n) + Int(e)
            guard from + Int(packed) <= b.count else { throw ZipError.damaged }
            let body = Data(b[from..<(from + Int(packed))])
            guard let plain = method == 0 ? (packed == size ? body : nil) : inflate(body, to: Int(size)), crc32(plain) == crc else { throw ZipError.damaged }
            files[name] = plain
        }
        return files
    }

    /// Never makes more than the size the file promised, so a small file can't fill the phone.
    private static func inflate(_ data: Data, to size: Int) -> Data? {
        guard size > 0 else { return Data() }
        var out = Data(count: size + 1)
        let made = out.withUnsafeMutableBytes { o in data.withUnsafeBytes { i -> Int in
            guard let o = o.bindMemory(to: UInt8.self).baseAddress, let i = i.bindMemory(to: UInt8.self).baseAddress else { return 0 }
            return compression_decode_buffer(o, size + 1, i, data.count, nil, COMPRESSION_ZLIB)
        } }
        return made == size ? out.prefix(size) : nil
    }

    private static let table: [UInt32] = (0..<256).map { n in (0..<8).reduce(UInt32(n)) { c, _ in c & 1 == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1 } }
    static func crc32(_ data: Data) -> UInt32 {
        ~data.withUnsafeBytes { raw in raw.reduce(~UInt32(0)) { table[Int(($0 ^ UInt32($1)) & 255)] ^ ($0 >> 8) } }
    }
}

private extension Data {
    mutating func put(_ v: UInt16) { append(UInt8(v & 255)); append(UInt8(v >> 8)) }
    mutating func put(_ v: UInt32) { put(UInt16(v & 0xFFFF)); put(UInt16(v >> 16)) }
}
private extension [UInt8] {
    func u16(_ i: Int) -> UInt16? { i >= 0 && i + 2 <= count ? UInt16(self[i]) | UInt16(self[i + 1]) << 8 : nil }
    func u32(_ i: Int) -> UInt32? { u16(i).flatMap { low in u16(i + 2).map { UInt32(low) | UInt32($0) << 16 } } }
}
