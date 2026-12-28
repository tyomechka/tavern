import Foundation

enum ViseModService {
    static let latestReleaseAPI = "https://api.github.com/repos/letilav0/VISE/releases/latest"

    static func scan(repoPath: String) -> ViseInstallInfo {
        var info = ViseInstallInfo()
        guard !repoPath.isEmpty else { return info }
        let binDir = EnvironmentScanner.stagedBinDir(repoPath: repoPath)
        info.binDir = binDir
        info.pluginsDir = (binDir as NSString).appendingPathComponent("plugins")
        info.scriptsDir = (binDir as NSString).appendingPathComponent("scripts")
        info.modsDir = (binDir as NSString).appendingPathComponent("mods")

        let fm = FileManager.default
        let corePath = (binDir as NSString).appendingPathComponent("vise_core.dll")
        let proxyOn = (binDir as NSString).appendingPathComponent("xinput1_4.dll")
        let proxyOff = (binDir as NSString).appendingPathComponent("xinput1_4.dll.off")

        info.isInstalled = fm.fileExists(atPath: corePath)
        info.isEnabled = fm.fileExists(atPath: proxyOn) || (!fm.fileExists(atPath: proxyOff) && info.isInstalled)

        // Check manifest version if present
        let manifestPath = (binDir as NSString).appendingPathComponent(".vise-install-manifest.json")
        if let data = fm.contents(atPath: manifestPath),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let ver = (json["version"] as? String) ?? (json["vise_version"] as? String) {
            info.detectedVersion = ver
        }

        info.items = []
            + scanDir(info.pluginsDir, category: .plugin, validExts: ["asi", "dll"])
            + scanDir(info.scriptsDir, category: .script, validExts: ["luau", "lua"])
            + scanDir(info.modsDir, category: .nativeMod, validExts: ["asi", "dll", "rpf", "awc", "meta"])

        return info
    }

    private static func scanDir(_ dir: String, category: ViseModItem.Category, validExts: Set<String>) -> [ViseModItem] {
        let fm = FileManager.default
        var items: [ViseModItem] = []

        func scanFolder(_ folder: String, forcedDisabled: Bool) {
            guard let entries = try? fm.contentsOfDirectory(atPath: folder) else { return }
            for entry in entries.sorted() {
                if entry.hasPrefix(".") || entry == "disabled" { continue }
                let full = (folder as NSString).appendingPathComponent(entry)
                var isDir: ObjCBool = false
                guard fm.fileExists(atPath: full, isDirectory: &isDir) else { continue }

                let isOffSuffix = entry.hasSuffix(".off")
                let baseName = isOffSuffix ? String(entry.dropLast(4)) : entry
                let ext = (baseName as NSString).pathExtension.lowercased()
                let enabled = !forcedDisabled && !isOffSuffix

                if isDir.boolValue {
                    if category == .nativeMod {
                        items.append(ViseModItem(id: full, name: baseName, path: full, category: category, isEnabled: enabled))
                    }
                } else if validExts.contains(ext) {
                    items.append(ViseModItem(id: full, name: baseName, path: full, category: category, isEnabled: enabled))
                }
            }
        }

        scanFolder(dir, forcedDisabled: false)
        // Also scan VISE's official `.disabled` subfolder (used for parked .asi plugins and .luau scripts)
        let disabledSub = (dir as NSString).appendingPathComponent(".disabled")
        if fm.fileExists(atPath: disabledSub) {
            scanFolder(disabledSub, forcedDisabled: true)
        }

        return items.sorted {
            if $0.isEnabled != $1.isEnabled { return $0.isEnabled }
            return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    static func toggleViseEnabled(binDir: String, enable: Bool) throws {
        let fm = FileManager.default
        let onPath = (binDir as NSString).appendingPathComponent("xinput1_4.dll")
        let offPath = (binDir as NSString).appendingPathComponent("xinput1_4.dll.off")
        if enable {
            if fm.fileExists(atPath: offPath), !fm.fileExists(atPath: onPath) {
                try fm.moveItem(atPath: offPath, toPath: onPath)
            }
        } else {
            if fm.fileExists(atPath: onPath), !fm.fileExists(atPath: offPath) {
                try fm.moveItem(atPath: onPath, toPath: offPath)
            }
        }
    }

    static func toggleMod(_ item: ViseModItem, enable: Bool) throws {
        let fm = FileManager.default
        let parent = (item.path as NSString).deletingLastPathComponent
        let inDisabledFolder = (parent as NSString).lastPathComponent == ".disabled"
        let rootDir = inDisabledFolder ? (parent as NSString).deletingLastPathComponent : parent

        let dst: String
        if enable {
            dst = (rootDir as NSString).appendingPathComponent(item.name)
        } else if item.category == .plugin || item.category == .script {
            let disabledDir = (rootDir as NSString).appendingPathComponent(".disabled")
            try fm.createDirectory(atPath: disabledDir, withIntermediateDirectories: true)
            dst = (disabledDir as NSString).appendingPathComponent(item.name)
        } else {
            dst = (rootDir as NSString).appendingPathComponent("\(item.name).off")
        }

        guard item.path != dst else { return }
        if fm.fileExists(atPath: dst) {
            throw NSError(domain: "ViseMod", code: 2, userInfo: [NSLocalizedDescriptionKey: "A file named \((dst as NSString).lastPathComponent) already exists."])
        }
        try fm.moveItem(atPath: item.path, toPath: dst)
    }

    static func deleteMod(_ item: ViseModItem) throws {
        try FileManager.default.trashItem(at: URL(fileURLWithPath: item.path), resultingItemURL: nil)
    }

    /// Fetches the latest VISE release metadata from github.com/letilav0/VISE.
    static func fetchLatestRelease() async -> (version: String, downloadURL: String)? {
        guard let url = URL(string: latestReleaseAPI) else { return nil }
        var req = URLRequest(url: url)
        req.setValue("Tavern-macOS-Launcher", forHTTPHeaderField: "User-Agent")
        req.timeoutInterval = 12
        do {
            let (data, _) = try await URLSession.shared.data(for: req)
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tag = json["tag_name"] as? String,
                  let assets = json["assets"] as? [[String: Any]] else {
                return nil
            }
            // Prefer VISE-Runner-Bundle-*-windows-x64.zip
            let bundle = assets.first {
                let name = ($0["name"] as? String ?? "").lowercased()
                return name.contains("runner-bundle") && name.contains("windows") && name.hasSuffix(".zip")
            } ?? assets.first {
                let name = ($0["name"] as? String ?? "").lowercased()
                return name.hasSuffix(".zip") && !name.contains("sdk") && !name.contains("manager")
            }
            guard let dl = bundle?["browser_download_url"] as? String else { return nil }
            return (tag, dl)
        } catch {
            return nil
        }
    }

    /// Downloads and installs the latest VISE runner bundle cleanly into `<repo>/target/macos/arm64ec/`.
    static func installLatestVise(
        repoPath: String,
        onStatus: @escaping @Sendable (String) -> Void
    ) async throws -> String {
        onStatus("Checking latest VISE release on GitHub...")
        guard let release = await fetchLatestRelease(),
              let dlURL = URL(string: release.downloadURL) else {
            throw NSError(
                domain: "ViseInstall",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Could not reach github.com/letilav0/VISE releases."]
            )
        }

        let binDir = EnvironmentScanner.stagedBinDir(repoPath: repoPath)
        let fm = FileManager.default
        try fm.createDirectory(atPath: binDir, withIntermediateDirectories: true)

        onStatus("Downloading VISE \(release.version)...")
        let (tmpZip, _) = try await URLSession.shared.download(from: dlURL)
        let stageDir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tavern-vise-stage-\(UUID().uuidString.prefix(8))")
        try fm.createDirectory(at: stageDir, withIntermediateDirectories: true)
        defer {
            try? fm.removeItem(at: tmpZip)
            try? fm.removeItem(at: stageDir)
        }

        onStatus("Extracting VISE \(release.version)...")
        let unzip = await GitSyncService.runCapture(
            executable: "/usr/bin/ditto",
            arguments: ["-x", "-k", tmpZip.path, stageDir.path]
        )
        guard unzip.exitCode == 0 else {
            throw NSError(domain: "ViseInstall", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to extract VISE archive: \(unzip.output)"])
        }

        // Locate directory containing vise_core.dll inside extracted bundle
        let payloadRoot = findFolderContaining(filename: "vise_core.dll", inside: stageDir) ?? stageDir

        onStatus("Installing VISE files into \(binDir)...")
        try mergeDirectory(from: payloadRoot, to: URL(fileURLWithPath: binDir), preserveExistingIni: true)

        // Ensure plugins/, scripts/, mods/ exist
        for sub in ["plugins", "scripts", "mods"] {
            try fm.createDirectory(atPath: (binDir as NSString).appendingPathComponent(sub), withIntermediateDirectories: true)
        }
        return release.version
    }

    /// Installs a user-supplied mod (`.asi`, `.luau`, `.lua`, `.dll`, `.zip`, or folder) into the right VISE directory.
    static func installModFile(from sourceURL: URL, binDir: String) async throws -> String {
        let fm = FileManager.default
        let pluginsDir = URL(fileURLWithPath: binDir).appendingPathComponent("plugins")
        let scriptsDir = URL(fileURLWithPath: binDir).appendingPathComponent("scripts")
        let modsDir = URL(fileURLWithPath: binDir).appendingPathComponent("mods")
        for dir in [pluginsDir, scriptsDir, modsDir] {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        let ext = sourceURL.pathExtension.lowercased()
        if ext == "asi" {
            let dst = pluginsDir.appendingPathComponent(sourceURL.lastPathComponent)
            if fm.fileExists(atPath: dst.path) { try fm.removeItem(at: dst) }
            try fm.copyItem(at: sourceURL, to: dst)
            return "Installed plugin \(sourceURL.lastPathComponent) into plugins/"
        }
        if ext == "luau" || ext == "lua" {
            let dst = scriptsDir.appendingPathComponent(sourceURL.lastPathComponent)
            if fm.fileExists(atPath: dst.path) { try fm.removeItem(at: dst) }
            try fm.copyItem(at: sourceURL, to: dst)
            return "Installed script \(sourceURL.lastPathComponent) into scripts/"
        }
        if ext == "zip" {
            let stage = URL(fileURLWithPath: NSTemporaryDirectory())
                .appendingPathComponent("tavern-mod-\(UUID().uuidString.prefix(8))")
            try fm.createDirectory(at: stage, withIntermediateDirectories: true)
            defer { try? fm.removeItem(at: stage) }

            let res = await GitSyncService.runCapture(executable: "/usr/bin/ditto", arguments: ["-x", "-k", sourceURL.path, stage.path])
            guard res.exitCode == 0 else {
                throw NSError(domain: "ViseMod", code: 3, userInfo: [NSLocalizedDescriptionKey: "Failed to unzip \(sourceURL.lastPathComponent)"])
            }

            // Unwrap single top-level directory if present
            let root = unwrapSingleFolder(stage)
            var installedCount = 0

            // Route known subfolders or individual files intelligently
            for known in ["plugins", "scripts", "mods"] {
                let sub = root.appendingPathComponent(known)
                if fm.fileExists(atPath: sub.path) {
                    try mergeDirectory(from: sub, to: URL(fileURLWithPath: binDir).appendingPathComponent(known), preserveExistingIni: false)
                    installedCount += 1
                }
            }

            if installedCount == 0 {
                // Scan extracted files and place .asi -> plugins, .luau/.lua -> scripts, else -> mods/<archiveName>/
                let contents = (try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
                var routedAny = false
                for item in contents where !item.lastPathComponent.hasPrefix(".") && item.lastPathComponent != "__MACOSX" {
                    let e = item.pathExtension.lowercased()
                    if e == "asi" {
                        let dst = pluginsDir.appendingPathComponent(item.lastPathComponent)
                        if fm.fileExists(atPath: dst.path) { try fm.removeItem(at: dst) }
                        try fm.copyItem(at: item, to: dst)
                        routedAny = true
                    } else if e == "luau" || e == "lua" {
                        let dst = scriptsDir.appendingPathComponent(item.lastPathComponent)
                        if fm.fileExists(atPath: dst.path) { try fm.removeItem(at: dst) }
                        try fm.copyItem(at: item, to: dst)
                        routedAny = true
                    }
                }
                if !routedAny {
                    let folderName = sourceURL.deletingPathExtension().lastPathComponent
                    let dst = modsDir.appendingPathComponent(folderName)
                    if fm.fileExists(atPath: dst.path) { try fm.removeItem(at: dst) }
                    try fm.copyItem(at: root, to: dst)
                }
            }
            return "Installed archive \(sourceURL.lastPathComponent)"
        }

        // Folder or other native mod file -> copy into mods/
        let dst = modsDir.appendingPathComponent(sourceURL.lastPathComponent)
        if fm.fileExists(atPath: dst.path) { try fm.removeItem(at: dst) }
        try fm.copyItem(at: sourceURL, to: dst)
        return "Installed \(sourceURL.lastPathComponent) into mods/"
    }

    private static func findFolderContaining(filename: String, inside root: URL) -> URL? {
        let fm = FileManager.default
        if fm.fileExists(atPath: root.appendingPathComponent(filename).path) { return root }
        guard let enumerator = fm.enumerator(at: root, includingPropertiesForKeys: [.isDirectoryKey]) else { return nil }
        for case let url as URL in enumerator {
            if url.lastPathComponent.lowercased() == filename.lowercased() {
                return url.deletingLastPathComponent()
            }
        }
        return nil
    }

    private static func unwrapSingleFolder(_ dir: URL) -> URL {
        let fm = FileManager.default
        let items = ((try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.isDirectoryKey])) ?? [])
            .filter { !$0.lastPathComponent.hasPrefix(".") && $0.lastPathComponent != "__MACOSX" }
        if items.count == 1,
           (try? items[0].resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
            return items[0]
        }
        return dir
    }

    private static func mergeDirectory(from src: URL, to dst: URL, preserveExistingIni: Bool) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: dst, withIntermediateDirectories: true)
        let items = try fm.contentsOfDirectory(at: src, includingPropertiesForKeys: [.isDirectoryKey])
        for item in items {
            let name = item.lastPathComponent
            if name == ".DS_Store" || name == "__MACOSX" || name.hasSuffix(".cmd") || name.hasSuffix(".bat") {
                continue
            }
            let target = dst.appendingPathComponent(name)
            let isDir = (try? item.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
            if isDir {
                try mergeDirectory(from: item, to: target, preserveExistingIni: preserveExistingIni)
            } else {
                if preserveExistingIni && name.lowercased() == "vise.ini" && fm.fileExists(atPath: target.path) {
                    continue
                }
                if fm.fileExists(atPath: target.path) {
                    try fm.removeItem(at: target)
                }
                try fm.copyItem(at: item, to: target)
            }
        }
    }
}
