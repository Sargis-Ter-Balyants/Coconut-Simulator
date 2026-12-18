#!/usr/bin/env swift
import AppKit

let arguments = CommandLine.arguments
guard arguments.count == 3, let shot = NSImage(contentsOfFile: arguments[1]) else {
    fputs("Usage: swift tools/feature_graphic.swift <rendered-scene.png> <output.png>\n", stderr)
    exit(2)
}
let width = 1024
let height = 500
let rect = NSRect(x: 0, y: 0, width: width, height: height)
guard let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
), let graphics = NSGraphicsContext(bitmapImageRep: bitmap) else { exit(1) }

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = graphics

let ink = NSColor(srgbRed: 0.035, green: 0.13, blue: 0.15, alpha: 1)
let orange = NSColor(srgbRed: 0.99, green: 0.72, blue: 0.53, alpha: 1)
let ivory = NSColor(srgbRed: 0.99, green: 0.94, blue: 0.86, alpha: 1)
ink.setFill()
rect.fill()

let picture = NSRect(x: 190, y: 0, width: 834, height: 500)
shot.draw(in: picture, from: .zero, operation: .sourceOver, fraction: 1)

let fade = NSGradient(colorsAndLocations:
    (ink, 0.0), (ink, 0.33),
    (ink.withAlphaComponent(0.62), 0.58), (ink.withAlphaComponent(0), 1.0)
)
fade?.draw(in: NSRect(x: 0, y: 0, width: 585, height: 500), angle: 0)

func draw(_ word: String, size: CGFloat, weight: NSFont.Weight, color: NSColor, x: CGFloat, y: CGFloat, tracking: CGFloat = 0) {
    (word as NSString).draw(at: NSPoint(x: x, y: y), withAttributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: color,
        .kern: tracking
    ])
}

draw("ALLMIGHTIES", size: 16, weight: .semibold, color: orange, x: 51, y: 357, tracking: 4)
draw("Coconut", size: 90, weight: .medium, color: ivory, x: 42, y: 244, tracking: -3)
draw("Out of Office", size: 44, weight: .regular, color: orange, x: 48, y: 187, tracking: -0.6)
draw("Your calendar is clear.", size: 19, weight: .regular, color: ivory, x: 50, y: 127)

NSGraphicsContext.restoreGraphicsState()
guard let png = bitmap.representation(using: .png, properties: [:]) else { exit(1) }
try png.write(to: URL(fileURLWithPath: arguments[2]), options: .atomic)
