import AppKit

let dir = URL(fileURLWithPath: CommandLine.arguments[1])
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1200, pixelsHigh: 630,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
NSGraphicsContext.current?.imageInterpolation = .high
NSColor(srgbRed: 23/255, green: 27/255, blue: 32/255, alpha: 1).setFill()
NSRect(x: 0, y: 0, width: 1200, height: 630).fill()
let mark = NSImage(contentsOf: dir.appendingPathComponent("mark.png"))!
mark.draw(in: NSRect(x: 78, y: 449, width: 104, height: 104))

func line(_ text: String, x: CGFloat = 80, y: CGFloat, size: CGFloat,
          weight: NSFont.Weight, color: NSColor = .white) {
    (text as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color
    ])
}
line("Daymark", x: 207, y: 473, size: 46, weight: .bold)
line("Plan your day.", y: 275, size: 96, weight: .bold)
line("Keep every note.", y: 172, size: 96, weight: .bold,
     color: NSColor(srgbRed: 108/255, green: 216/255, blue: 195/255, alpha: 1))
line("macOS & Linux · Pure Blood · Offline-First", y: 67, size: 33, weight: .medium,
     color: NSColor(white: 0.8, alpha: 1))
try bitmap.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent("og-card.png"))

// Preserve fractional color values when reducing the mark to favicon size.
let icon = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 64, pixelsHigh: 64,
    bitsPerSample: 16, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: icon)
NSGraphicsContext.current?.imageInterpolation = .high
mark.draw(in: NSRect(x: 0, y: 0, width: 64, height: 64))
try icon.representation(using: .png, properties: [:])!.write(
    to: dir.appendingPathComponent("brand/daymark-mark-64.png"))
