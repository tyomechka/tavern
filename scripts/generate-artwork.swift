import AppKit
import CoreGraphics
import Foundation

// Generates Tavern AppIcon.png (1024x1024):
// Signature map-blip pink (#FF9AD1) background + crisp matte-black beer mug motif.

func savePNG(_ image: CGImage, to url: URL) throws {
    let rep = NSBitmapImageRep(cgImage: image)
    guard let data = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "Artwork", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to encode PNG"])
    }
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try data.write(to: url)
}

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor {
    let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
    return CGColor(colorSpace: cs, components: [r, g, b, a])!
}

func renderAppIcon(to url: URL) throws {
    let size: CGFloat = 1024
    let cs = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
    let ctx = CGContext(
        data: nil,
        width: Int(size),
        height: Int(size),
        bitsPerComponent: 8,
        bytesPerRow: Int(size) * 4,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high

    let inset: CGFloat = 96
    let rect = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let radius: CGFloat = 186
    let bgPath = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)

    // Soft macOS icon drop shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 36, color: color(0, 0, 0, 0.35))
    ctx.addPath(bgPath)
    ctx.setFillColor(color(1.0, 0.604, 0.820, 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    // Clip to squircle
    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()

    // Signature map-blip pink (#FF9AD1) with subtle studio depth
    let pinkGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            color(1.000, 0.655, 0.847, 1.0), // #FFA7D8
            color(1.000, 0.604, 0.820, 1.0), // #FF9AD1 exact map blip pink
            color(0.945, 0.525, 0.757, 1.0)  // #F186C1
        ] as CFArray,
        locations: [0.0, 0.52, 1.0]
    )!
    ctx.drawLinearGradient(
        pinkGrad,
        start: CGPoint(x: size * 0.5, y: size - inset),
        end: CGPoint(x: size * 0.5, y: inset),
        options: []
    )

    // Subtle crisp inner highlight border
    ctx.addPath(bgPath)
    ctx.setStrokeColor(color(1.0, 1.0, 1.0, 0.28))
    ctx.setLineWidth(6)
    ctx.strokePath()

    // Draw the matte-black beer mug into an isolated transparency layer so cutouts reveal the seamless pink gradient
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    let black = color(0.045, 0.045, 0.055, 1.0)

    let mugLeft: CGFloat = 304
    let mugRight: CGFloat = 626
    let mugBottom: CGFloat = 256
    let mugTop: CGFloat = 612
    let mugW = mugRight - mugLeft
    let mugH = mugTop - mugBottom

    // 1. C-shaped handle on right
    let handleOuter = CGPath(
        roundedRect: CGRect(x: mugRight - 28, y: 340, width: 146, height: 218),
        cornerWidth: 64,
        cornerHeight: 64,
        transform: nil
    )
    ctx.setFillColor(black)
    ctx.addPath(handleOuter)
    ctx.fillPath()

    // Punch handle hole cleanly using .clear
    ctx.saveGState()
    ctx.setBlendMode(.clear)
    let handleHole = CGPath(
        roundedRect: CGRect(x: mugRight - 6, y: 388, width: 76, height: 122),
        cornerWidth: 34,
        cornerHeight: 34,
        transform: nil
    )
    ctx.addPath(handleHole)
    ctx.fillPath()
    ctx.restoreGState()

    // 2. Chunky beer mug body
    let bodyPath = CGMutablePath()
    let botR: CGFloat = 46
    bodyPath.move(to: CGPoint(x: mugLeft, y: mugTop))
    bodyPath.addLine(to: CGPoint(x: mugRight, y: mugTop))
    bodyPath.addLine(to: CGPoint(x: mugRight, y: mugBottom + botR))
    bodyPath.addQuadCurve(to: CGPoint(x: mugRight - botR, y: mugBottom), control: CGPoint(x: mugRight, y: mugBottom))
    bodyPath.addLine(to: CGPoint(x: mugLeft + botR, y: mugBottom))
    bodyPath.addQuadCurve(to: CGPoint(x: mugLeft, y: mugBottom + botR), control: CGPoint(x: mugLeft, y: mugBottom))
    bodyPath.closeSubpath()
    ctx.setFillColor(black)
    ctx.addPath(bodyPath)
    ctx.fillPath()

    // 3. Heavy base lip
    let basePath = CGPath(
        roundedRect: CGRect(x: mugLeft - 14, y: mugBottom - 16, width: mugW + 28, height: 42),
        cornerWidth: 21,
        cornerHeight: 21,
        transform: nil
    )
    ctx.addPath(basePath)
    ctx.fillPath()

    // 4. Three vertical glass-flute cutouts (seamless gradient shows through)
    ctx.saveGState()
    ctx.setBlendMode(.clear)
    let fluteW: CGFloat = 34
    let fluteH: CGFloat = mugH - 116
    let fluteY: CGFloat = mugBottom + 56
    for fx in [CGFloat(368), 448, 528] {
        let flute = CGPath(
            roundedRect: CGRect(x: fx, y: fluteY, width: fluteW, height: fluteH),
            cornerWidth: fluteW / 2,
            cornerHeight: fluteW / 2,
            transform: nil
        )
        ctx.addPath(flute)
    }
    ctx.fillPath()
    ctx.restoreGState()

    // 5. Billowing foam crown cleanly floating 20px above the mug rim (zero rim overlap!)
    ctx.setFillColor(black)
    let foamBaseY = mugTop + 26
    let foamPuffs: [(cx: CGFloat, cy: CGFloat, r: CGFloat)] = [
        (344, foamBaseY + 56, 62),
        (422, foamBaseY + 96, 74),
        (514, foamBaseY + 92, 72),
        (588, foamBaseY + 54, 58),
        (466, foamBaseY + 46, 64)
    ]
    for p in foamPuffs {
        ctx.addEllipse(in: CGRect(x: p.cx - p.r, y: p.cy - p.r, width: p.r * 2, height: p.r * 2))
    }
    ctx.addPath(CGPath(
        roundedRect: CGRect(x: 282, y: foamBaseY, width: 364, height: 64),
        cornerWidth: 32,
        cornerHeight: 32,
        transform: nil
    ))
    ctx.fillPath()

    ctx.endTransparencyLayer()
    ctx.restoreGState()

    guard let img = ctx.makeImage() else { throw NSError(domain: "Artwork", code: 2) }
    try savePNG(img, to: url)
}

let args = CommandLine.arguments
let outDir = args.count > 1 ? URL(fileURLWithPath: args[1]) : URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
try renderAppIcon(to: outDir.appendingPathComponent("AppIcon.png"))
print("Generated seamless Pink + Black Beer Mug AppIcon.png in \(outDir.path)")
