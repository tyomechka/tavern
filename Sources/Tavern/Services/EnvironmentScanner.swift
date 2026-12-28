import Foundation

struct ShaderCacheStatus: Equatable {
    var isWarm: Bool = false
    var cacheDir: String = ""
    var shaderBucketsCount: Int = 0
    var pipelineBytes: Int64 = 0
    var lastUpdated: Date?

    var summaryText: String {
        if isWarm {
            let sizeStr = pipelineBytes > 0
                ? ByteCountFormatter.string(fromByteCount: pipelineBytes, countStyle: .file)
                : "\(shaderBucketsCount) buckets"
            return "Shaders Warm (\(sizeStr))"
        }
        return "Shaders Cold — Prewarm Recommended"
    }
}

struct BuildCapabilities: Equatable {
    var supportsAntiLag: Bool = false       // PR #63 (anti_lag.rs)
    var supportsRedstoneFG: Bool = false    // PR #64 (redstone patch / fsr4 redstone runtime)
    var supportsOptInPerfPack: Bool = false // PR #65 (sun_shadows.rs / agx_valu.rs)
    var supportsVisualFixPack: Bool = false // PR #65 (light_vs.rs)
}

struct DetectedEnvironment {
    var vodkaRepoCandidates: [String] = []
    var gameFilesCandidates: [String] = []
    var dataDirCandidates: [String] = []
    var fsr4SourceCandidates: [String] = []
    var hasVodkaBinary: Bool = false
    var hasGPTKOrWine: Bool = false
    var hasGit: Bool = false
    var hasCleanShot: Bool = false
    var shaderCache = ShaderCacheStatus()
    var capabilities = BuildCapabilities()
}

enum EnvironmentScanner {
    static func scan(currentRepo: String, currentGame: String) -> DetectedEnvironment {
        var result = DetectedEnvironment()
        let fm = FileManager.default
        let home = NSHomeDirectory()

        // 1. Scan for vodka-macos checkouts
        let repoGuesses = [
            currentRepo,
            "\(home)/vodka-macos",
            "\(home)/vodka-macos-expanded"
        ].filter { !$0.isEmpty }

        for path in repoGuesses {
            if fm.fileExists(atPath: (path as NSString).appendingPathComponent("start-macos.sh")),
               !result.vodkaRepoCandidates.contains(path) {
                result.vodkaRepoCandidates.append(path)
            }
        }
        if let items = try? fm.contentsOfDirectory(atPath: home) {
            for item in items where item.lowercased().contains("vodka") {
                let full = (home as NSString).appendingPathComponent(item)
                if fm.fileExists(atPath: (full as NSString).appendingPathComponent("start-macos.sh")),
                   !result.vodkaRepoCandidates.contains(full) {
                    result.vodkaRepoCandidates.append(full)
                }
            }
        }

        // 2. Scan ~/Games generically for any folder containing game_scarlett_master.exe / common.rpf
        var gameGuesses: [String] = []
        if !currentGame.isEmpty { gameGuesses.append(currentGame) }
        let gamesRoot = "\(home)/Games"
        if let subdirs = try? fm.contentsOfDirectory(atPath: gamesRoot) {
            for sub in subdirs where !sub.hasPrefix(".") {
                gameGuesses.append((gamesRoot as NSString).appendingPathComponent(sub))
            }
        }
        for path in gameGuesses {
            if isValidGameDir(path), !result.gameFilesCandidates.contains(path) {
                result.gameFilesCandidates.append(path)
            }
        }

        // 3. Scan ~/.cache/vodka-macos for data dirs
        let cacheRoot = "\(home)/.cache/vodka-macos"
        let preferredData = [
            "\(cacheRoot)/data-ps5-pro",
            "\(cacheRoot)/data"
        ]
        for path in preferredData where fm.fileExists(atPath: path) {
            if !result.dataDirCandidates.contains(path) {
                result.dataDirCandidates.append(path)
            }
        }
        if let cacheItems = try? fm.contentsOfDirectory(atPath: cacheRoot) {
            for item in cacheItems where item.hasPrefix("data") && !item.contains("backup") {
                let full = (cacheRoot as NSString).appendingPathComponent(item)
                var isDir: ObjCBool = false
                if fm.fileExists(atPath: full, isDirectory: &isDir), isDir.boolValue,
                   !result.dataDirCandidates.contains(full) {
                    result.dataDirCandidates.append(full)
                }
            }
        }

        // 4. FSR 4 runtime source candidates
        let activeRepo = result.vodkaRepoCandidates.first ?? currentRepo
        if !activeRepo.isEmpty {
            let fsrCandidates = [
                "\(activeRepo)/fsr4-v4.8.3",
                "\(activeRepo)/fsr4-native-macos"
            ]
            for c in fsrCandidates where fm.fileExists(atPath: c) {
                result.fsr4SourceCandidates.append(c)
            }
            result.hasVodkaBinary =
                fm.fileExists(atPath: "\(activeRepo)/target/macos/arm64ec/vodka.exe") ||
                fm.fileExists(atPath: "\(activeRepo)/target/release/vodka.exe")
            result.capabilities = detectCapabilities(repoPath: activeRepo, fsrCandidates: result.fsr4SourceCandidates)
        }

        // 5. Runtime tools & shader cache status
        result.hasGPTKOrWine =
            fm.fileExists(atPath: "\(cacheRoot)/tools/MetalSharp-Wine.app") ||
            fm.fileExists(atPath: "\(cacheRoot)/gptk") ||
            fm.fileExists(atPath: "/Applications/CrossOver.app") ||
            fm.fileExists(atPath: "/Applications/CrossOver Preview.app")
        result.hasGit = fm.fileExists(atPath: "/usr/bin/git") || fm.fileExists(atPath: "/opt/homebrew/bin/git")
        result.hasCleanShot = fm.fileExists(atPath: "/Applications/CleanShot X.app")
        result.shaderCache = scanShaderCache()

        return result
    }

    static func detectCapabilities(repoPath: String, fsrCandidates: [String]) -> BuildCapabilities {
        let fm = FileManager.default
        var caps = BuildCapabilities()
        guard !repoPath.isEmpty else { return caps }

        caps.supportsAntiLag = fm.fileExists(atPath: "\(repoPath)/crates/larp-gpu/src/anti_lag.rs")
        caps.supportsOptInPerfPack =
            fm.fileExists(atPath: "\(repoPath)/crates/larp-gpu/src/sun_shadows.rs") ||
            fm.fileExists(atPath: "\(repoPath)/crates/larp-shader/src/emit/lower/agx_valu.rs")
        caps.supportsVisualFixPack = fm.fileExists(atPath: "\(repoPath)/crates/larp-gpu/src/pipeline/light_vs.rs")

        let hasRedstonePatch = fm.fileExists(atPath: "\(repoPath)/tools/macos/patches/fsr4-redstone-fg.patch")
        let hasRedstoneRuntime = fsrCandidates.contains { dir in
            fm.fileExists(atPath: "\(dir)/src/redstone_fg.mm")
                || fm.fileExists(atPath: "\(dir)/src/redstone")
                || fm.fileExists(atPath: "\(dir)/redstone")
        }
        let hasRedstoneWeights = fm.fileExists(atPath: "\(NSHomeDirectory())/.cache/vodka-macos/redstone-402/weights-m5.bin")
            || fm.fileExists(atPath: "\(NSHomeDirectory())/.cache/vodka-macos/redstone-402/weights-simd.bin")
        caps.supportsRedstoneFG = hasRedstonePatch || hasRedstoneRuntime || hasRedstoneWeights

        return caps
    }

    static func scanShaderCache() -> ShaderCacheStatus {
        let fm = FileManager.default
        let home = NSHomeDirectory()
        let playRoot = "\(home)/.cache/vodka-macos/translator-comparison/.play"
        var best = ShaderCacheStatus()

        let variants = (try? fm.contentsOfDirectory(atPath: playRoot)) ?? []
        for variant in variants where !variant.hasPrefix(".") {
            let cacheParent = "\(playRoot)/\(variant)/cache"
            let metalDirs = (try? fm.contentsOfDirectory(atPath: cacheParent)) ?? []
            for metalDir in metalDirs where metalDir.hasPrefix("d3dmetal") {
                let fullCache = "\(cacheParent)/\(metalDir)"
                let shadersDir = "\(fullCache)/shaders"
                let pipelinesDir = "\(fullCache)/pipelines"

                let buckets = ((try? fm.contentsOfDirectory(atPath: shadersDir)) ?? [])
                    .filter { !$0.hasPrefix(".") }.count

                var pipeBytes: Int64 = 0
                var newest: Date?
                for file in ["created-shaders.bin", "created-pipelines.bin", "drawn-pipelines.txt"] {
                    let fpath = "\(pipelinesDir)/\(file)"
                    if let attrs = try? fm.attributesOfItem(atPath: fpath) {
                        pipeBytes += (attrs[.size] as? NSNumber)?.int64Value ?? 0
                        if let m = attrs[.modificationDate] as? Date {
                            newest = max(newest ?? .distantPast, m)
                        }
                    }
                }

                let isWarm = buckets >= 32 || pipeBytes >= 5_000_000
                if pipeBytes >= best.pipelineBytes || (isWarm && !best.isWarm) {
                    best = ShaderCacheStatus(
                        isWarm: isWarm,
                        cacheDir: fullCache,
                        shaderBucketsCount: buckets,
                        pipelineBytes: pipeBytes,
                        lastUpdated: newest
                    )
                }
            }
        }
        return best
    }

    static func isValidGameDir(_ path: String) -> Bool {
        let fm = FileManager.default
        return fm.fileExists(atPath: (path as NSString).appendingPathComponent("game_scarlett_master.exe"))
            || fm.fileExists(atPath: (path as NSString).appendingPathComponent("common.rpf"))
    }

    /// Returns the live `.play/<variant>/bin` directory used at runtime by `start-macos.sh --play`
    /// (falling back to `<repo>/target/macos/arm64ec` or `target/release` before first play).
    static func stagedBinDir(repoPath: String) -> String {
        let fm = FileManager.default
        let playRoot = "\(NSHomeDirectory())/.cache/vodka-macos/translator-comparison/.play"

        if let variants = try? fm.contentsOfDirectory(atPath: playRoot) {
            var candidates: [(path: String, hasVise: Bool, modDate: Date)] = []
            for v in variants where !v.hasPrefix(".") {
                let bin = "\(playRoot)/\(v)/bin"
                var isDir: ObjCBool = false
                if fm.fileExists(atPath: bin, isDirectory: &isDir), isDir.boolValue {
                    let hasVise = fm.fileExists(atPath: "\(bin)/vise_core.dll")
                    let mod = ((try? fm.attributesOfItem(atPath: bin))?[.modificationDate] as? Date) ?? .distantPast
                    candidates.append((bin, hasVise, mod))
                }
            }
            // Prefer a live .play bin that has VISE installed; otherwise most recently updated .play bin
            if let best = candidates.sorted(by: { a, b in
                if a.hasVise != b.hasVise { return a.hasVise }
                return a.modDate > b.modDate
            }).first {
                return best.path
            }
        }

        if !repoPath.isEmpty {
            let arm64ec = (repoPath as NSString).appendingPathComponent("target/macos/arm64ec")
            if fm.fileExists(atPath: arm64ec) { return arm64ec }
            let release = (repoPath as NSString).appendingPathComponent("target/release")
            if fm.fileExists(atPath: release) { return release }
            return arm64ec
        }
        return ""
    }

    /// Returns all known bin directories (live `.play/*/bin` plus `<repo>/target/macos/arm64ec`) for syncing shared files.
    static func allBinDirs(repoPath: String) -> [String] {
        let fm = FileManager.default
        var dirs: [String] = []
        let primary = stagedBinDir(repoPath: repoPath)
        if !primary.isEmpty { dirs.append(primary) }
        if !repoPath.isEmpty {
            let arm64ec = (repoPath as NSString).appendingPathComponent("target/macos/arm64ec")
            if fm.fileExists(atPath: arm64ec), !dirs.contains(arm64ec) {
                dirs.append(arm64ec)
            }
        }
        return dirs
    }
}
