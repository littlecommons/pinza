import Foundation

/// A color of a fabric, written "#8a4b2f".
public struct Tint: Codable, Hashable, Sendable {
    public var red, green, blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) { self.red = min(max(red, 0), 1); self.green = min(max(green, 0), 1); self.blue = min(max(blue, 0), 1) }
    public init(hex: UInt32) { self.init(Double(hex >> 16 & 255) / 255, Double(hex >> 8 & 255) / 255, Double(hex & 255) / 255) }
    public init?(_ text: String) {
        let t = text.hasPrefix("#") ? String(text.dropFirst()) : text
        guard t.count == 6, let v = UInt32(t, radix: 16) else { return nil }
        self.init(hex: v)
    }
    public var hex: UInt32 {
        let r = UInt32((red * 255).rounded()), g = UInt32((green * 255).rounded()), b = UInt32((blue * 255).rounded())
        return (r << 16) | (g << 8) | b
    }
    public var text: String { let h = String(hex, radix: 16); return "#" + String(repeating: "0", count: 6 - h.count) + h }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.singleValueContainer(), t = try c.decode(String.self)
        guard let v = Tint(t) else { throw DecodingError.dataCorruptedError(in: c, debugDescription: "not a color: \(t)") }
        self = v
    }
    public func encode(to encoder: any Encoder) throws { var c = encoder.singleValueContainer(); try c.encode(text) }
    // Two colors are the same when they are written the same.
    public static func == (a: Tint, b: Tint) -> Bool { a.hex == b.hex }
    public func hash(into h: inout Hasher) { h.combine(hex) }

    /// Lightness, green to red, blue to yellow, the way eyes see them (CIE Lab).
    public var lab: (l: Double, a: Double, b: Double) {
        func line(_ v: Double) -> Double { if v <= 0.04045 { return v / 12.92 }; let x: Double = (v + 0.055) / 1.055; return pow(x, 2.4) }
        let r = line(red), g = line(green), b = line(blue)
        func f(_ t: Double) -> Double { if t > 0.008856 { return cbrt(t) }; let x: Double = 7.787 * t; return x + 16.0 / 116.0 }
        // Taken apart, because the compiler can't work out long sums in reasonable time.
        func sum(_ kr: Double, _ kg: Double, _ kb: Double) -> Double { let p = kr * r, q = kg * g, s = kb * b; return p + q + s }
        let lx = sum(0.4124, 0.3576, 0.1805), ly = sum(0.2126, 0.7152, 0.0722), lz = sum(0.0193, 0.1192, 0.9505)
        let x = f(lx / 0.95047), y = f(ly), z = f(lz / 1.08883)
        let light: Double = 116 * y, redness: Double = x - y, yellowness: Double = y - z
        return (light - 16, 500 * redness, 200 * yellowness)
    }
    public var lightness: Double { lab.l }
    public var chroma: Double { let c = lab; return (c.a * c.a + c.b * c.b).squareRoot() }
    public func distance(to o: Tint) -> Double {
        let p = lab, q = o.lab
        // Hue counts more than lightness: a shaded red is still red.
        let l = p.l - q.l, a = p.a - q.a, b = p.b - q.b
        let sum: Double = 0.55 * l * l + a * a + b * b
        return sum.squareRoot()
    }
    public func mixed(with o: Tint, _ t: Double) -> Tint { Tint(red + (o.red - red) * t, green + (o.green - green) * t, blue + (o.blue - blue) * t) }

    // MARK: The palette

    public enum Family: String, CaseIterable, Sendable, Codable { case white, black, grey, brown, red, pink, orange, yellow, green, blue, purple
        public var name: String { rawValue }
        public var sample: Tint { switch self { case .white: .named("white"); case .black: .named("black"); case .grey: .named("grey"); case .brown: .named("brown"); case .red: .named("red"); case .pink: .named("pink"); case .orange: .named("orange"); case .yellow: .named("mustard"); case .green: .named("green"); case .blue: .named("blue"); case .purple: .named("purple") } }
    }
    public struct Swatch: Identifiable, Hashable, Sendable { public let name: String, tint: Tint, family: Family; public var id: String { name } }

    /// Fabric colors, softened a little so that they live well together.
    public static let palette: [Swatch] = table.map { Swatch(name: $0.0, tint: Tint(hex: $0.1), family: $0.2) }
    private static let table: [(String, UInt32, Family)] = [
        ("white", 0xF8F5EE, .white), ("cream", 0xEFE3C8, .white), ("beige", 0xD9C6A5, .brown), ("sand", 0xC9AD80, .brown), ("camel", 0xB98A55, .brown), ("brown", 0x80543A, .brown), ("chocolate", 0x4C3128, .brown),
        ("black", 0x26252A, .black), ("charcoal", 0x4B4C52, .grey), ("grey", 0x85868A, .grey), ("light grey", 0xBFBFBE, .grey), ("silver", 0xD2D5D8, .grey),
        ("navy", 0x26324F, .blue), ("denim", 0x54749A, .blue), ("blue", 0x3565A8, .blue), ("light blue", 0xA9C3DA, .blue), ("teal", 0x2A7476, .blue),
        ("green", 0x3B7350, .green), ("forest", 0x294638, .green), ("olive", 0x6F7043, .green), ("sage", 0xA3B296, .green), ("mint", 0xBADCC9, .green),
        ("butter", 0xF1DE94, .yellow), ("mustard", 0xD5A02F, .yellow), ("gold", 0xC79B4B, .yellow), ("orange", 0xDF7C37, .orange), ("rust", 0xB2542F, .orange), ("terracotta", 0xC77A5C, .orange),
        ("red", 0xBF3434, .red), ("burgundy", 0x6E2436, .red), ("pink", 0xDF8BA3, .pink), ("blush", 0xEBC5BD, .pink), ("fuchsia", 0xC23A79, .pink),
        ("lilac", 0xBBA9D1, .purple), ("purple", 0x6C4A8C, .purple), ("plum", 0x5A2F50, .purple),
    ]

    public static func named(_ name: String) -> Tint { palette.first { $0.name == name }?.tint ?? Tint(hex: 0x808080) }
    public var swatch: Swatch { Self.palette.min { $0.tint.distance(to: self) < $1.tint.distance(to: self) }! }
    public var name: String { swatch.name }
    public var family: Family { swatch.family }
}
