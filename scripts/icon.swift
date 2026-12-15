import AppKit

let folder = CommandLine.arguments[1]
for size in [16, 32, 128, 256, 512] {
  for factor in [1, 2] {
    let n = size * factor
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let scale = CGFloat(n) / 1024
    NSGraphicsContext.current!.cgContext.scaleBy(x: scale, y: scale)
    let tile = NSBezierPath(
      roundedRect: NSRect(x: 92, y: 92, width: 840, height: 840), xRadius: 194, yRadius: 194)
    NSGradient(colors: [
      NSColor(red: 0.46, green: 0.09, blue: 0.13, alpha: 1),
      NSColor(red: 0.07, green: 0.03, blue: 0.08, alpha: 1),
    ])!.draw(in: tile, angle: -65)
    NSColor.white.withAlphaComponent(0.22).setStroke()
    tile.lineWidth = 7
    tile.stroke()
    let orb = NSBezierPath(ovalIn: NSRect(x: 212, y: 212, width: 600, height: 600))
    orb.addClip()
    let moon = NSBezierPath()
    moon.append(orb)
    moon.appendOval(in: NSRect(x: 360, y: 360, width: 494, height: 494))
    moon.windingRule = .evenOdd
    NSGradient(colors: [
      .systemOrange, .systemRed, NSColor(red: 0.85, green: 0.02, blue: 0.16, alpha: 1),
    ])!.draw(in: moon, angle: -62)
    NSColor(red: 1, green: 0.72, blue: 0.48, alpha: 1).setFill()
    NSBezierPath(ovalIn: NSRect(x: 519, y: 519, width: 154, height: 154)).fill()
    NSGraphicsContext.restoreGraphicsState()
    let suffix = factor == 1 ? "" : "@2x"
    try bitmap.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "\(folder)/icon_\(size)x\(size)\(suffix).png"))
  }
}
