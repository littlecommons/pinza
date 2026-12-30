import CoreGraphics
import Foundation
import ImageIO
import os
import UniformTypeIdentifiers

public enum Pictures {
    /// Long side of what is kept. Enough for a full screen, and a closet of hundreds stays small.
    public static let side = 1400

    /// The picture upright and no larger than needed. What the camera wrote into it, such as the place, is not carried over.
    public static func image(_ data: Data, side: Int = side) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary), CGImageSourceGetCount(source) > 0 else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: side] as CFDictionary)
    }
    private static let line = DispatchQueue(label: "pictures", qos: .userInitiated)
    /// The same for a page full of pictures: one after the other, on a thread of its own. Reading a HEIC blocks its thread until others have
    /// helped. Many at once in Swift's own tasks take every thread there is, then wait for each other forever, and the whole page stays empty.
    /// A picture that nobody waits for any more is skipped.
    public static func read(_ data: Data, side: Int = side) async -> CGImage? {
        let unwanted = Unwanted()
        return await withTaskCancellationHandler {
            await withCheckedContinuation { c in line.async { c.resume(returning: unwanted.value ? nil : image(data, side: side)) } }
        } onCancel: { unwanted.value = true }
    }
    private final class Unwanted: Sendable {
        private let lock = OSAllocatedUnfairLock(initialState: false)
        var value: Bool { get { lock.withLock { $0 } } set { lock.withLock { $0 = newValue } } }
    }
    public static func jpeg(_ image: CGImage) -> Data? { write(image, .jpeg, 0.82) }
    /// Keeps what is see-through. HEIC is about a tenth of a PNG, which is the way out where HEIC can't be written.
    public static func clear(_ image: CGImage) -> Data? { write(image, .heic, 0.8) ?? write(image, .png, 1) }
    /// A photo ready to be kept.
    public static func prepare(_ data: Data) -> Data? { image(data).flatMap(kept) }
    /// Without see-through parts as a JPEG, which is small. With them in a way that keeps them.
    static func kept(_ image: CGImage) -> Data? { SeeThrough(image)?.isSolid ?? true ? jpeg(image) : clear(image) }

    /// A part of a picture, made smaller when it's too large. Every kind of PNG comes out in the same colors and with its see-through parts.
    static func part(_ image: CGImage, _ box: CGRect? = nil, side: Int = side, on ground: CGColor? = nil, margin: CGFloat = 0) -> CGImage? {
        guard let i = box.map({ image.cropping(to: $0) }) ?? image else { return nil }
        let s = min(CGFloat(side) / CGFloat(max(i.width, i.height)), 1), w = max((CGFloat(i.width) * s).rounded(), 1), h = max((CGFloat(i.height) * s).rounded(), 1), m = (max(w, h) * margin).rounded()
        guard let c = CGContext(data: nil, width: Int(w + 2 * m), height: Int(h + 2 * m), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        if let ground { c.setFillColor(ground); c.fill(CGRect(x: 0, y: 0, width: w + 2 * m, height: h + 2 * m)) }
        c.interpolationQuality = .high; c.draw(i, in: CGRect(x: m, y: m, width: w, height: h)); return c.makeImage()
    }

    private static func write(_ image: CGImage, _ type: UTType, _ quality: Double) -> Data? {
        let out = NSMutableData()
        guard let to = CGImageDestinationCreateWithData(out, type.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(to, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        return CGImageDestinationFinalize(to) && out.length > 0 ? out as Data : nil
    }

    /// Width over height.
    public static func aspect(_ data: Data) -> Double? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil), let p = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = p[kCGImagePropertyPixelWidth] as? Double, let h = p[kCGImagePropertyPixelHeight] as? Double, h > 0 else { return nil }
        return w / h
    }
    static func ending(_ data: Data) -> String {
        if data.starts(with: [0xFF, 0xD8]) { "jpg" } else if data.starts(with: [0x89, 0x50]) { "png" } else { "heic" }
    }

    /// A picture from a file, as it is when it's fine, and made again when it is too large or says where it was taken.
    static func checked(_ data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil), let p = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = p[kCGImagePropertyPixelWidth] as? Int, let h = p[kCGImagePropertyPixelHeight] as? Int else { return nil }
        if max(w, h) <= side * 2, p[kCGImagePropertyGPSDictionary] == nil { return data }
        guard let small = image(data) else { return nil }
        return kept(small)
    }
}
