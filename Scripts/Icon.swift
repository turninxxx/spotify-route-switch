import AppKit

for n in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let side = n * scale
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8,
      samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
      bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let context = NSGraphicsContext.current!.cgContext
    let ratio = CGFloat(side) / 1024
    context.scaleBy(x: ratio, y: ratio)
    let bg = NSBezierPath(
      roundedRect: NSRect(x: 90, y: 90, width: 844, height: 844), xRadius: 202, yRadius: 202)
    NSGradient(
      starting: NSColor(srgbRed: 0.12, green: 0.19, blue: 0.20, alpha: 1),
      ending: NSColor(srgbRed: 0.024, green: 0.060, blue: 0.070, alpha: 1))!.draw(
        in: bg, angle: -90)
    let mint = NSColor(srgbRed: 0.26, green: 0.95, blue: 0.64, alpha: 1)
    mint.setFill()
    NSBezierPath(
      roundedRect: NSRect(x: 222, y: 205, width: 580, height: 196), xRadius: 98, yRadius: 98
    ).fill()
    NSColor(srgbRed: 0.04, green: 0.10, blue: 0.09, alpha: 1).setFill()
    NSBezierPath(ovalIn: NSRect(x: 628, y: 227, width: 152, height: 152)).fill()
    NSColor.white.setFill()
    let note = NSBezierPath()
    note.move(to: NSPoint(x: 345, y: 515))
    note.line(to: NSPoint(x: 345, y: 754))
    note.line(to: NSPoint(x: 735, y: 826))
    note.line(to: NSPoint(x: 735, y: 565))
    note.line(to: NSPoint(x: 682, y: 565))
    note.line(to: NSPoint(x: 682, y: 720))
    note.line(to: NSPoint(x: 398, y: 665))
    note.line(to: NSPoint(x: 398, y: 515))
    note.close()
    note.fill()
    for (x, y) in [(238, 455), (575, 505)] {
      NSBezierPath(ovalIn: NSRect(x: x, y: y, width: 160, height: 120)).fill()
    }
    NSGraphicsContext.restoreGraphicsState()
    let path = ".build/Switch.iconset/icon_\(n)x\(n)" + (scale == 1 ? "" : "@2x") + ".png"
    try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
  }
}
