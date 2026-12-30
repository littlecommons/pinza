import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum Pictures {
    /// Long side of what is kept. Enough for a full screen, and a closet of hundreds stays small.
    public static let side = 1400

    /// The picture upright and no larger than needed. What the camera wrote into it, such as the place, is not carried over.
    public static func image(_ data: Data, side: Int = side) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary), CGImageSourceGetCount(source) > 0 else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: side] as CFDictionary)
    }
    public static func jpeg(_ image: CGImage) -> Data? { write(image, .jpeg, 0.82) }
    /// Keeps what is see-through. HEIC is about a tenth of a PNG, which is the way out where HEIC can't be written.
    public static func clear(_ image: CGImage) -> Data? { write(image, .heic, 0.8) ?? write(image, .png, 1) }
    /// A photo ready to be kept.
    public static func prepare(_ data: Data) -> Data? { image(data).flatMap(jpeg) }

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
        return p[kCGImagePropertyHasAlpha] as? Bool == true ? clear(small) : jpeg(small)
    }
}
