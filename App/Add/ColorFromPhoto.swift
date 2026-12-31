import Exchange
import Model
import PhotosUI
import SwiftUI

/// Takes a color out of a photo: a finger on the fabric, and the color under it.
struct ColorFromPhoto: View {
    let done: (Tint) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var item: PhotosPickerItem?
    @State private var image: CGImage?
    @State private var spot = UnitPoint.center
    @State private var tint = Tint.named("sage")
    @State private var trouble = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if let image {
                    GeometryReader { g in
                        let a = CGFloat(image.width) / CGFloat(image.height), w = min(g.size.width, g.size.height * a), h = w / a
                        ZStack(alignment: .topLeading) {
                            Image(decorative: image, scale: 1).resizable().frame(width: w, height: h).clipShape(.rect(cornerRadius: 14))
                            Circle().fill(Color(tint)).strokeBorder(.white, lineWidth: 4).frame(width: 62, height: 62).position(x: spot.x * w, y: max(spot.y * h - 48, 20))
                            Circle().strokeBorder(.white, lineWidth: 2.5).frame(width: 16, height: 16).position(x: spot.x * w, y: spot.y * h)
                        }
                        .frame(width: w, height: h).contentShape(.rect).gesture(DragGesture(minimumDistance: 0).onChanged { v in spot = UnitPoint(x: min(max(v.location.x / w, 0), 1), y: min(max(v.location.y / h, 0), 1)); read() }).frame(width: g.size.width, height: g.size.height)
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel("photo, the color in the middle of it is \(tint.name)")
                    Text("touch the color you want.").foregroundStyle(.quiet)
                    Button("use \(tint.name)") { done(tint); dismiss() }.buttonStyle(BigButton())
                } else {
                    Spacer(); Text("choose a photo, then touch the color you want in it.").multilineTextAlignment(.center).foregroundStyle(.quiet); if trouble { Text("that picture couldn't be read.").foregroundStyle(.alert) }
                }
                let label = image == nil ? "choose a photo" : "another photo"
                PhotosPicker(selection: $item, matching: .images, preferredItemEncoding: .current) { Label(label, systemImage: "photo.on.rectangle") }.buttonStyle(ChipButton())
                if image == nil { Spacer() }
            }
            .column().padding(.vertical, 12).page().navigationTitle("a color from a photo").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button("cancel", systemImage: "xmark") { dismiss() } } }
        }
        .tint(.ink)
        .onChange(of: item) { guard let item else { return }; Task { let d = try? await item.loadTransferable(type: Data.self); let i = await Self.small(d); trouble = i == nil; if let i { image = i; spot = .center; read() } } }
    }
    @concurrent private static func small(_ d: Data?) async -> CGImage? {
        guard let d, let s = CGImageSourceCreateWithData(d as CFData, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 1200] as CFDictionary)
    }
    /// The middle of what is around the finger, because fabric is never one color.
    private func read() {
        guard let image else { return }
        let r = max(CGFloat(max(image.width, image.height)) / 90, 2), c = CGRect(x: spot.x * CGFloat(image.width) - r, y: spot.y * CGFloat(image.height) - r, width: r * 2, height: r * 2).intersection(CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard !c.isEmpty, let bit = image.cropping(to: c), let x = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
        x.interpolationQuality = .medium; x.draw(bit, in: CGRect(x: 0, y: 0, width: 1, height: 1)); guard let p = x.data?.bindMemory(to: UInt8.self, capacity: 4), p[3] > 40 else { return }
        let a = Double(p[3]); tint = Tint(Double(p[0]) / a, Double(p[1]) / a, Double(p[2]) / a)
    }
}
