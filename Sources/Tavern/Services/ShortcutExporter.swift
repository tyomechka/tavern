import AppKit
import Foundation

enum ShortcutExporter {
    /// Creates a self-contained double-clickable `.app` bundle that launches the game
    /// directly with the chosen profile settings, optional custom icon image, and optional screenshot helper.
    static func exportAppBundle(
        appName: String,
        destinationFolder: URL,
        config: TavernConfig,
        profile: LaunchProfile,
        customIconURL: URL? = nil
    ) throws -> URL {
        let cleanName = appName.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeName = cleanName.isEmpty ? "Tavern Quick Launch" : cleanName
        let appURL = destinationFolder.appendingPathComponent("\(safeName).app")
        let contentsURL = appURL.appendingPathComponent("Contents")
        let macOSURL = contentsURL.appendingPathComponent("MacOS")
        let resourcesURL = contentsURL.appendingPathComponent("Resources")

        let fm = FileManager.default
        if fm.fileExists(atPath: appURL.path) {
            try fm.removeItem(at: appURL)
        }
        try fm.createDirectory(at: macOSURL, withIntermediateDirectories: true)
        try fm.createDirectory(at: resourcesURL, withIntermediateDirectories: true)

        // Bundle screenshot helper inside the shortcut app itself so it stays portable
        var helperInsideShortcut: String?
        if config.screenshotHotkey.enabled, let helperSrc = LaunchService.screenshotHelperPath() {
            let dst = macOSURL.appendingPathComponent("tavern-screenshot-helper")
            try? fm.copyItem(atPath: helperSrc, toPath: dst.path)
            try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: dst.path)
            helperInsideShortcut = dst.path
        }

        // Build or copy AppIcon.icns (supports user-uploaded PNG/JPG/WebP/HEIC or .icns)
        let targetIcns = resourcesURL.appendingPathComponent("AppIcon.icns")
        if let customIconURL {
            try installCustomIcon(from: customIconURL, toIcns: targetIcns)
        } else if let icnsSrc = Bundle.main.resourceURL?.appendingPathComponent("AppIcon.icns"),
                  fm.fileExists(atPath: icnsSrc.path) {
            try? fm.copyItem(at: icnsSrc, to: targetIcns)
        }

        // Write Info.plist
        let bundleId = "com.tavern.shortcut.\(safeName.lowercased().filter { $0.isLetter || $0.isNumber })"
        let plist = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>CFBundleExecutable</key>
            <string>launch</string>
            <key>CFBundleIdentifier</key>
            <string>\(bundleId)</string>
            <key>CFBundleName</key>
            <string>\(safeName)</string>
            <key>CFBundleDisplayName</key>
            <string>\(safeName)</string>
            <key>CFBundlePackageType</key>
            <string>APPL</string>
            <key>CFBundleIconFile</key>
            <string>AppIcon</string>
            <key>CFBundleVersion</key>
            <string>1.0</string>
            <key>LSUIElement</key>
            <true/>
        </dict>
        </plist>
        """
        try plist.write(to: contentsURL.appendingPathComponent("Info.plist"), atomically: true, encoding: .utf8)

        // Generate self-contained launch script
        var script = LaunchService.generateLaunchScript(
            config: config,
            profile: profile,
            includeScreenshotHelper: helperInsideShortcut != nil
        )
        if let helperInside = helperInsideShortcut, let originalHelper = LaunchService.screenshotHelperPath() {
            script = script.replacingOccurrences(of: LaunchService.shellQuote(originalHelper), with: LaunchService.shellQuote(helperInside))
        }

        let launchURL = macOSURL.appendingPathComponent("launch")
        try script.write(to: launchURL, atomically: true, encoding: .utf8)
        try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: launchURL.path)

        // Touch bundle so Finder refreshes the custom icon immediately
        try? fm.setAttributes([.modificationDate: Date()], ofItemAtPath: appURL.path)

        return appURL
    }

    private static func installCustomIcon(from sourceURL: URL, toIcns destinationIcns: URL) throws {
        let fm = FileManager.default
        if sourceURL.pathExtension.lowercased() == "icns" {
            try fm.copyItem(at: sourceURL, to: destinationIcns)
            return
        }
        guard let image = NSImage(contentsOf: sourceURL) else {
            throw NSError(domain: "ShortcutIcon", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not load selected icon image."])
        }

        // Render centered 1024x1024 macOS squircle-clipped PNG so any rectangular image looks native in Finder/Dock
        let tmpDir = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("tavern-icon-\(UUID().uuidString.prefix(8))")
        let iconsetDir = tmpDir.appendingPathComponent("AppIcon.iconset")
        try fm.createDirectory(at: iconsetDir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tmpDir) }

        let masterPNG = tmpDir.appendingPathComponent("master.png")
        let masterSize: CGFloat = 1024
        guard let cs = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(
                  data: nil,
                  width: Int(masterSize),
                  height: Int(masterSize),
                  bitsPerComponent: 8,
                  bytesPerRow: Int(masterSize) * 4,
                  space: cs,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            throw NSError(domain: "ShortcutIcon", code: 2)
        }
        ctx.interpolationQuality = .high
        let inset: CGFloat = 96
        let rect = CGRect(x: inset, y: inset, width: masterSize - inset * 2, height: masterSize - inset * 2)
        let clipPath = CGPath(roundedRect: rect, cornerWidth: 184, cornerHeight: 184, transform: nil)
        ctx.addPath(clipPath)
        ctx.clip()

        // Aspect-fill into the squircle
        var proposed = CGRect(origin: .zero, size: image.size)
        if let cg = image.cgImage(forProposedRect: &proposed, context: nil, hints: nil) {
            let iw = CGFloat(cg.width), ih = CGFloat(cg.height)
            let scale = max(rect.width / max(iw, 1), rect.height / max(ih, 1))
            let dw = iw * scale, dh = ih * scale
            let drawRect = CGRect(x: rect.midX - dw / 2, y: rect.midY - dh / 2, width: dw, height: dh)
            ctx.draw(cg, in: drawRect)
        }
        guard let outCG = ctx.makeImage(),
              let pngData = NSBitmapImageRep(cgImage: outCG).representation(using: .png, properties: [:]) else {
            throw NSError(domain: "ShortcutIcon", code: 3)
        }
        try pngData.write(to: masterPNG)

        // Generate standard macOS iconset sizes using sips + iconutil
        for sz in [16, 32, 128, 256, 512] {
            for (suffix, px) in [("", sz), ("@2x", sz * 2)] {
                let p = Process()
                p.executableURL = URL(fileURLWithPath: "/usr/bin/sips")
                p.arguments = ["-z", "\(px)", "\(px)", masterPNG.path, "--out", iconsetDir.appendingPathComponent("icon_\(sz)x\(sz)\(suffix).png").path]
                p.standardOutput = FileHandle.nullDevice
                p.standardError = FileHandle.nullDevice
                try p.run()
                p.waitUntilExit()
            }
        }
        let iu = Process()
        iu.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
        iu.arguments = ["-c", "icns", iconsetDir.path, "-o", destinationIcns.path]
        iu.standardOutput = FileHandle.nullDevice
        iu.standardError = FileHandle.nullDevice
        try iu.run()
        iu.waitUntilExit()
        if iu.terminationStatus != 0 {
            throw NSError(domain: "ShortcutIcon", code: 4, userInfo: [NSLocalizedDescriptionKey: "iconutil failed to build .icns"])
        }
    }
}
