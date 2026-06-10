// Renders the Terminalita app icon (a dark terminal window with a green
// prompt) as a 1024x1024 PNG. Usage: swift make-icon.swift <output.png>
import AppKit

let size: CGFloat = 1024
let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"

let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

// macOS icon grid: content sits inside a margin on a transparent canvas.
let inset: CGFloat = 100
let body = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let radius: CGFloat = 185
let squircle = NSBezierPath(roundedRect: body, xRadius: radius, yRadius: radius)

// Window body: near-black with a faint green cast, darker at the bottom.
NSGradient(
    starting: NSColor(calibratedRed: 0.10, green: 0.14, blue: 0.10, alpha: 1),
    ending: NSColor(calibratedRed: 0.02, green: 0.045, blue: 0.025, alpha: 1)
)?.draw(in: squircle, angle: -90)

NSGraphicsContext.saveGraphicsState()
squircle.addClip()

// Title bar.
let barHeight: CGFloat = 120
NSColor(calibratedRed: 0.16, green: 0.20, blue: 0.16, alpha: 1).setFill()
NSRect(x: body.minX, y: body.maxY - barHeight, width: body.width, height: barHeight).fill()
NSColor(calibratedRed: 0.30, green: 0.55, blue: 0.35, alpha: 0.5).setFill()
NSRect(x: body.minX, y: body.maxY - barHeight - 4, width: body.width, height: 4).fill()

// Traffic-light dots.
let dotColors: [NSColor] = [
    NSColor(calibratedRed: 1.00, green: 0.37, blue: 0.34, alpha: 1),
    NSColor(calibratedRed: 1.00, green: 0.77, blue: 0.25, alpha: 1),
    NSColor(calibratedRed: 0.30, green: 0.85, blue: 0.39, alpha: 1),
]
for (i, color) in dotColors.enumerated() {
    color.setFill()
    let x = body.minX + 70 + CGFloat(i) * 78
    NSBezierPath(ovalIn: NSRect(x: x, y: body.maxY - barHeight / 2 - 26, width: 52, height: 52)).fill()
}

// Dim "code lines" for texture.
let lineGreen = NSColor(calibratedRed: 0.35, green: 0.85, blue: 0.45, alpha: 0.22)
let lineWidths: [CGFloat] = [0.60, 0.42, 0.30]
for (i, fraction) in lineWidths.enumerated() {
    lineGreen.setFill()
    let y = body.minY + 80 + CGFloat(i) * 58
    NSBezierPath(
        roundedRect: NSRect(x: body.minX + 90, y: y, width: body.width * fraction, height: 24),
        xRadius: 12, yRadius: 12
    ).fill()
}

// The big green prompt: "> " plus a block cursor.
let green = NSColor(calibratedRed: 0.36, green: 1.0, blue: 0.47, alpha: 1)
let promptFont = NSFont.monospacedSystemFont(ofSize: 380, weight: .bold)
let prompt = ">" as NSString
let attrs: [NSAttributedString.Key: Any] = [.font: promptFont, .foregroundColor: green]
let promptSize = prompt.size(withAttributes: attrs)
let promptX = body.minX + 110
let promptY = body.midY - promptSize.height / 2 + 90
prompt.draw(at: NSPoint(x: promptX, y: promptY), withAttributes: attrs)

green.setFill()
NSRect(x: promptX + promptSize.width + 45, y: promptY + 130, width: 150, height: 235).fill()

NSGraphicsContext.restoreGraphicsState()

// Subtle green edge glow.
NSColor(calibratedRed: 0.36, green: 1.0, blue: 0.47, alpha: 0.35).setStroke()
let border = NSBezierPath(roundedRect: body.insetBy(dx: 4, dy: 4), xRadius: radius - 4, yRadius: radius - 4)
border.lineWidth = 8
border.stroke()

image.unlockFocus()

guard
    let tiff = image.tiffRepresentation,
    let rep = NSBitmapImageRep(data: tiff),
    let png = rep.representation(using: .png, properties: [:])
else {
    fatalError("could not encode PNG")
}
try png.write(to: URL(fileURLWithPath: output))
print("wrote \(output)")
