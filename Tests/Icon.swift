import AppKit

for base in [16, 32, 128, 256, 512] {
    for factor in 1...2 {
        let size = base * factor
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let graphics = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.current = graphics
        let c = graphics.cgContext
        c.scaleBy(x: CGFloat(size)/100, y: CGFloat(size)/100)
        let bg = NSBezierPath(roundedRect: CGRect(x: 8, y: 8, width: 84, height: 84), xRadius: 20, yRadius: 20)
        NSGradient(starting: NSColor(srgbRed: 0.07, green: 0.15, blue: 0.35, alpha: 1), ending: NSColor(srgbRed: 0.08, green: 0.5, blue: 0.77, alpha: 1))!.draw(in: bg, angle: 60)
        c.setLineCap(.round)
        c.setLineJoin(.round)
        c.setStrokeColor(NSColor.white.cgColor)
        c.setLineWidth(6)
        c.strokeEllipse(in: CGRect(x: 24, y: 34, width: 42, height: 42))
        c.move(to: CGPoint(x: 60, y: 40))
        c.addLine(to: CGPoint(x: 75, y: 25))
        c.strokePath()
        c.setLineWidth(3.7)
        c.setStrokeColor(NSColor(srgbRed: 0.5, green: 1, blue: 0.91, alpha: 1).cgColor)
        for direction: CGFloat in [-1,1] {
            c.move(to: CGPoint(x: 45 + 9*direction, y: 55))
            c.addLine(to: CGPoint(x: 45 + 9*direction, y: 55 + 9*direction))
            c.addLine(to: CGPoint(x: 45, y: 55 + 9*direction))
            c.strokePath()
        }
        graphics.flushGraphics()
        NSGraphicsContext.current = nil
        let suffix = factor == 2 ? "@2x" : ""
        try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "build/MagicZoom.iconset/icon_\(base)x\(base)\(suffix).png"))
    }
}

// Store PNG representations in the standard ICNS container.
func sizeBytes(_ length: Int) -> Data {
    var value = UInt32(length).bigEndian
    return withUnsafeBytes(of: &value) { Data($0) }
}
var images = Data()
for (code, size) in [("icp4","16x16"), ("ic11","16x16@2x"), ("icp5","32x32"), ("ic12","32x32@2x"), ("ic07","128x128"), ("ic13","128x128@2x"), ("ic08","256x256"), ("ic14","256x256@2x"), ("ic09","512x512"), ("ic10","512x512@2x")] {
    let data = try Data(contentsOf: URL(fileURLWithPath: "build/MagicZoom.iconset/icon_\(size).png"))
    images += Data(code.utf8) + sizeBytes(data.count + 8) + data
}
let icon = Data("icns".utf8) + sizeBytes(images.count+8) + images
try icon.write(to: URL(fileURLWithPath: "build/MagicZoom.icns"))
