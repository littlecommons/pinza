// The picture with the names and icons to choose from: swift tools/names.swift docs/names.png (after tools/icons.sh)
import AppKit
let names = [("pinza", "clothespin. short, easy to say in both languages, and it's what marks what you wear.", true), ("tendal", "the washing line. warm, a little regional: in mexico it's tendedero.", true),
             ("perchero", "the coat rail. the plainest: everyone knows at once what it is.", true), ("ojal", "buttonhole. tiny and pretty, but the j is hard in english.", false), ("canasto", "the laundry basket. friendly, but only about the washing.", false)]
let w = 1500, h = 1420, rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep); NSGraphicsContext.current!.imageInterpolation = .high
func rgb(_ v: UInt32) -> NSColor { NSColor(srgbRed: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255, alpha: 1) }
func serif(_ s: CGFloat) -> NSFont { NSFont(descriptor: NSFont.systemFont(ofSize: s, weight: .medium).fontDescriptor.withDesign(.serif)!, size: s)! }
func text(_ s: String, _ f: NSFont, _ c: UInt32, _ r: CGRect) { (s as NSString).draw(with: CGRect(x: r.minX, y: Double(h) - r.maxY, width: r.width, height: r.height), options: .usesLineFragmentOrigin, attributes: [.font: f, .foregroundColor: rgb(c)]) }
func icon(_ path: String, _ x: Double, _ y: Double, _ s: Double) {
    let r = CGRect(x: x, y: Double(h) - y - s, width: s, height: s)
    NSGraphicsContext.saveGraphicsState(); NSBezierPath(roundedRect: r, xRadius: s * 0.225, yRadius: s * 0.225).addClip(); NSImage(contentsOfFile: path)!.draw(in: r); NSGraphicsContext.restoreGraphicsState()
}
rgb(0xF7F0E2).setFill(); CGRect(x: 0, y: 0, width: w, height: h).fill()
var y = 70.0
for (name, why, drawn) in names {
    if drawn {
        icon("work/icons/\(name)/light.png", 70, y, 280); icon("work/icons/\(name)/dark.png", 380, y, 280)
        icon("work/icons/\(name)/light.png", 690, y + 30, 90); icon("work/icons/\(name)/dark.png", 690, y + 160, 90)
        text(name + (name == "pinza" ? "  ·  my pick" : ""), serif(66), 0x2A2521, CGRect(x: 850, y: y + 40, width: 620, height: 90)); text(why, .systemFont(ofSize: 31), 0x655A4E, CGRect(x: 852, y: y + 132, width: 580, height: 140)); y += 360
    } else {
        text(name, serif(54), 0x2A2521, CGRect(x: 70, y: y, width: 400, height: 80)); text(why, .systemFont(ofSize: 31), 0x655A4E, CGRect(x: 380, y: y + 20, width: 1050, height: 60)); y += 130
    }
}
try rep.representation(using: .png, properties: [:])!.write(to: URL(filePath: CommandLine.arguments[1]))
