#!/bin/bash
# Draws the app icon and the menu bar icon from the SVG files in docs/images.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cat > "$work/render.swift" <<'SWIFT'
import AppKit
let a = CommandLine.arguments
let size = Int(a[2])!
let margin = CGFloat(size) * CGFloat(Double(a[4])!)
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                              samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                              colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
NSImage(contentsOfFile: a[1])!.draw(in: NSRect(x: 0, y: 0, width: size, height: size).insetBy(dx: margin, dy: margin))
try! bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[3]))
SWIFT
swiftc "$work/render.swift" -o "$work/render"

# macOS app icons keep an empty margin: the tile is 824 of 1024 points wide.
margin=0.09765625
mkdir "$work/AppIcon.iconset"
for size in 16 32 128 256 512; do
    "$work/render" docs/images/logo.svg $size "$work/AppIcon.iconset/icon_${size}x${size}.png" $margin
    "$work/render" docs/images/logo.svg $((size * 2)) "$work/AppIcon.iconset/icon_${size}x${size}@2x.png" $margin
done
iconutil -c icns "$work/AppIcon.iconset" -o Resources/AppIcon.icns
"$work/render" docs/images/menubar.svg 18 Resources/MenuBarIcon.png 0
"$work/render" docs/images/menubar.svg 36 Resources/MenuBarIcon@2x.png 0
"$work/render" docs/images/logo.svg 512 docs/images/logo.png 0
