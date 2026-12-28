import AppKit
import Foundation

enum LaunchService {
    static let standardPath =
        "\(NSHomeDirectory())/.cargo/bin:/opt/homebrew/opt/rustup/bin:/opt/homebrew/opt/llvm/bin:/opt/homebrew/bin:/opt/homebrew/opt/mingw-w64/toolchain-x86_64/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

    static func buildEnvironment(config: TavernConfig, profile: LaunchProfile) -> [(String, String)] {
        let repo = config.vodkaRepoPath
        var env: [(String, String)] = []
        func set(_ k: String, _ v: String) { env.append((k, v)) }

        set("VODKA_CROSSARCH_RELEASE", "1")
        if profile.metal4 { set("D3DM_MTL4", "1") }

        // Upscaler & FSR 4
        if profile.upscaler != .off {
            set("VODKA_FSR4", profile.upscaler.rawValue)
            let fsrSrc = profile.fsr4SourcePath.isEmpty
                ? (repo as NSString).appendingPathComponent("fsr4-v4.8.3")
                : profile.fsr4SourcePath
            if FileManager.default.fileExists(atPath: fsrSrc) {
                set("VODKA_FSR4_SRC", fsrSrc)
            }
        }

        // Frame Generation
        switch profile.frameGen {
        case .off, .metalfx2x:
            break
        case .redstone2x:
            set("FSR4_FG", "redstone")
            set("FSR4_ANR_PACING", "\(profile.redstonePacingHz)")
        case .redstone3x:
            set("FSR4_FG", "redstone3x")
            set("FSR4_ANR_PACING", "\(profile.redstonePacingHz)")
            if profile.redstoneHairGuard { set("FSR4_REDSTONE3X_HAIR_GUARD", "1") }
        }

        // Anti-Lag & Input
        set("LARP_ANTI_LAG", profile.antiLag ? "1" : "0")
        set("LARP_INPUT_FRESH", profile.freshInput ? "1" : "0")
        set("LARP_PROMPTS", profile.glyphStyle.rawValue)

        switch profile.inputMode {
        case .both:
            set("LARP_MNK", "1")
        case .pcOnly:
            set("LARP_MNK", "1")
            set("LARP_SDL", "0")
            set("LARP_DUALSENSE", "0")
        case .controllerOnly:
            set("LARP_MNK", "0")
        }

        set("LARP_DS_TRIGGERS", profile.dualSenseTriggers ? "1" : "0")
        if profile.dualSenseTriggers && profile.dualSenseTriggerStrength > 0 {
            set("LARP_DS_TRIGGER_STRENGTH", "\(profile.dualSenseTriggerStrength)")
        }
        set("LARP_DS_LIGHTBAR", profile.dualSenseLightbar ? "1" : "0")
        set("LARP_DS_TOUCHPAD", profile.dualSenseTouchpad ? "on" : "0")

        let key = profile.panelKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !key.isEmpty && key.uppercased() != "F10" {
            set("LARP_PANEL_KEY", key)
        }

        // Display, Audio & macOS Session QoL
        if profile.noLetterbox { set("LARP_NO_LETTERBOX", "1") }
        if profile.forceStereoAudio { set("LARP_MACOS_STEREO", "1") }
        if profile.keepAwake { set("VODKA_KEEP_AWAKE", "1") }
        // Pause Menu -> Exit Game enabled by default (can be turned off in Advanced / Experimental)
        set("LARP_EXIT_GAME", "1")

        // Data & Game Directories
        if !config.dataDirPath.isEmpty {
            set("LARP_DATA_DIR", config.dataDirPath)
        } else if profile.consolePreset == .ps5Pro {
            let ps5Dir = "\(NSHomeDirectory())/.cache/vodka-macos/data-ps5-pro"
            if FileManager.default.fileExists(atPath: ps5Dir) {
                set("LARP_DATA_DIR", ps5Dir)
            }
        }
        if !config.gameFilesPath.isEmpty {
            set("VODKA_GAME_DIR", config.gameFilesPath)
        }

        // Performance Opt-In Pack
        if profile.tequilaShaders { set("LARP_TEQUILA_SHADERS", "1") }
        if profile.halvesLocalKnown { set("LARP_HALVES_LOCAL_FOR", "known") }
        if profile.ldsWaits { set("LARP_LDS_WAITS", "1") }
        if profile.guardedSelects { set("LARP_GUARDED_SELECTS", "1") }
        set("LARP_CHARGRAPH_FUSE", "0")
        if profile.tempoRT { set("LARP_TEMPO_RT", "1") }
        if profile.tempoPack { set("LARP_TEMPO_PACK", "1") }
        if profile.rayBinOpt { set("LARP_RAY_BIN_OPT", "1") }
        if profile.agxFastValu { set("LARP_MACOS_AGX_FAST_VALU", "1") }
        if profile.deadBarriers { set("LARP_MACOS_DEAD_BARRIERS", "1") }
        if profile.bitcodePasses {
            set("LARP_CLAMP_HOIST", "1")
            set("LARP_TWIN_STRIPS", "1")
            set("LARP_JOIN_EDGES", "1")
        }

        if profile.macosCoreOptimizations {
            set("LARP_SWAPCHAIN_BUFFERS", "3")
            set("LARP_DSTORAGE_STAGING_MB", "256")
            set("LARP_INFLATE_CACHE_MB", "2048")
            set("LARP_TITLE_PRIORITY", "flat")
            set("LARP_WATCH_HOT", "1")
            set("LARP_GUARD_HOT", "200")
            set("LARP_FRAME_PACING", "0")
            set("LARP_ASYNC_COMPUTE", "0")
            set("LARP_SUBRENDER_LPT", "off")
            set("LARP_METALFX_FG_OUTPUT_REAL", "1")
            set("LARP_HEAP_DIRECT", "parallel")
            set("LARP_OBJECT_DIRECT", "1")
            set("LARP_MACOS_FAST_WAIT", "1")
            set("LARP_MACOS_RT_REUSE", "1")
            set("LARP_MACOS_RT_COPIES", "1")
            set("LARP_MACOS_RT_SPECIALIZE", "1")
            set("LARP_MACOS_RT_VERTEX_COPY", "1")
            set("LARP_MACOS_TLAS_REFIT", "0")
            set("LARP_RT_SCOPED_BARRIERS", "1")
            set("LARP_SHARPEN_RCAS_TILE", "1")
            set("LARP_MACOS_TBDR_DISCARD", "1")
            set("LARP_MACOS_MESH_DEPTH", "1")
            set("LARP_MESH_DECLARED_PRUNE", "1")
            set("LARP_MACOS_DIRECT_RECORDS", "1")
            set("LARP_MACOS_EC_RECORDS", "1")
            set("LARP_MACOS_STREAMING", "1")
            set("LARP_TEXTURE_AT_CACHE", "1")
            set("LARP_BARRIER_PRUNE", "1")
            set("LARP_MACOS_DISJOINT_CARD_COPY", "1")
            set("LARP_MACOS_SCATTER_LEAST", "2")
            set("LARP_MACOS_FOLIAGE", "1")
            set("LARP_INLINE_COMPUTE_V2", "1")
            set("LARP_INLINE_GRAPHICS_BIND", "1")
            set("LARP_MACOS_FRAME_LEAD", "4")
            set("LARP_FAST_SIMULATION", "0")
        }

        // Visual Fixes & Quality
        set("LARP_ANISOTROPY", "\(profile.anisotropy)")
        if profile.weatherFix { set("LARP_WEATHER_FIX", "1") }
        if profile.conservativeGrid {
            set("LARP_CONSERVATIVE_GRID", "hybrid")
            set("LARP_CONSERVATIVE_GRID_LAYERS", "8")
        }
        if profile.wireFix { set("LARP_WIRE_FIX", "1") }
        if profile.fullSunShadows { set("LARP_FULL_SUN_SHADOWS", "1") }
        if profile.waterReflectFix { set("LARP_WATER_REFLECT_FIX", "1") }
        if profile.fidelityRT { set("LARP_FIDELITY_RT", "1") }
        if profile.lightLimits { set("LARP_LIGHT_LIMITS", "1") }
        if profile.depth16Bias { set("LARP_DEPTH16_BIAS", "1") }
        if profile.sharperTextures { set("LARP_SHARPER_TEXTURES", "1") }
        set("LARP_SUN_SHADOW_DISTANCE", String(format: "%.1f", profile.sunShadowDistance))
        set("LARP_SUN_SHADOW_SHARPNESS", String(format: "%.1f", profile.sunShadowSharpness))

        // HDR
        if profile.hdrEnabled {
            set("D3DM_ENABLE_HDR", "1")
            set("LARP_HDR", "1")
            set("LARP_HDR_RENODX", "0")
            set("LARP_MACOS_HDR_COMPOSITE", "1")
            set("DARNER_HDR_MAX_NITS", "\(profile.hdrMaxNits)")
            set("DARNER_HDR_PAPER_WHITE", "\(profile.hdrPaperWhite)")
        } else {
            set("D3DM_ENABLE_HDR", "0")
            set("LARP_HDR", "0")
        }

        // Overlay & Screenshots (always binds LARP_PHOTO_DIR so in-game Photo Studio & hotkey share the exact folder)
        set("LARP_PERF_OVERLAY", profile.perfOverlay ? "1" : "0")
        let photoDir = config.screenshotHotkey.saveDirectory.trimmingCharacters(in: .whitespacesAndNewlines)
        set("LARP_PHOTO_DIR", photoDir.isEmpty ? (NSHomeDirectory() as NSString).appendingPathComponent("Desktop/Screenshots") : photoDir)

        // Owned store add-on entitlements (LARP_OWNED)
        var ownedIDs: [String] = []
        if profile.enableAddon1 { ownedIDs.append("9PN4LLBR8RCH") }
        if profile.enableAddon2 { ownedIDs.append("9PLVSSH8849X") }
        for raw in profile.ownedEntitlements.split(separator: ",") {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty && !ownedIDs.contains(trimmed) {
                ownedIDs.append(trimmed)
            }
        }
        if !ownedIDs.isEmpty {
            set("LARP_OWNED", ownedIDs.joined(separator: ","))
        }

        // Experimental flag overrides from Settings -> Experimental
        for key in profile.experimentalOverrides.keys.sorted() {
            if let val = profile.experimentalOverrides[key], !val.trimmingCharacters(in: .whitespaces).isEmpty {
                env.removeAll { $0.0 == key }
                set(key, val)
            }
        }

        // Custom user KEY=VALUE overrides (applied last)
        for rawLine in profile.customEnvLines.components(separatedBy: .newlines) {
            let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, !trimmed.hasPrefix("#"),
                  let eq = trimmed.firstIndex(of: "=") else { continue }
            let key = String(trimmed[..<eq]).trimmingCharacters(in: .whitespaces)
            let val = String(trimmed[trimmed.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if !key.isEmpty {
                env.removeAll { $0.0 == key }
                set(key, val)
            }
        }

        return env
    }

    static func buildCLIArgs(config: TavernConfig, profile: LaunchProfile) -> [String] {
        var args = ["--play"]
        if profile.selective { args.append("--selective") }

        let wine = config.customWinePath.trimmingCharacters(in: .whitespacesAndNewlines)
        if !wine.isEmpty { args += ["--wine", shellQuote(wine)] }
        let gptk = config.customGPTKPath.trimmingCharacters(in: .whitespacesAndNewlines)
        if !gptk.isEmpty { args += ["--gptk", shellQuote(gptk)] }

        switch profile.consolePreset {
        case .seriesS: args.append("--series-s")
        case .seriesX, .ps5Pro: args.append("--series-x")
        }

        if profile.ramProfile != .auto {
            args += ["--ram-profile", profile.ramProfile.rawValue]
        }
        if profile.lowMemory {
            args.append("--low-memory")
        }
        if profile.drawDistance != 100 && [70, 80, 90].contains(profile.drawDistance) {
            args += ["--draw-distance", "\(profile.drawDistance)"]
        }

        let outputVal: String = {
            if profile.resolution == .custom {
                let c = profile.customResolution.trimmingCharacters(in: .whitespacesAndNewlines)
                return c.isEmpty ? "1080p" : c
            }
            return profile.resolution.rawValue
        }()
        args += ["--output", outputVal]

        if profile.renderScale >= 0.995 {
            args += ["--render-scale", "native"]
        } else {
            args += ["--render-scale", String(format: "%.4f", profile.renderScale)]
        }
        args += ["--fps", profile.fpsCap <= 0 ? "uncapped" : "\(profile.fpsCap)"]
        args.append(profile.vsync ? "--vsync" : "--no-vsync")
        if profile.borderless { args.append("--borderless") }
        if profile.frameGen == .off {
            args.append("--no-framegen")
        } else {
            args.append("--framegen")
        }
        return args
    }

    static func previewShellCommand(config: TavernConfig, profile: LaunchProfile) -> String {
        let env = buildEnvironment(config: config, profile: profile)
        let args = buildCLIArgs(config: config, profile: profile)
        var lines: [String] = []
        lines.append("cd \(shellQuote(config.vodkaRepoPath.isEmpty ? "/path/to/vodka-macos" : config.vodkaRepoPath)) && \\")
        for (k, v) in env {
            lines.append("  \(k)=\(shellQuote(v)) \\")
        }
        lines.append("  ./start-macos.sh \(args.joined(separator: " "))")
        return lines.joined(separator: "\n")
    }

    /// Syncs `Prompts = ...` into `bindings.ini` across live & staged bin dirs so glyph preferences always apply.
    static func syncBindingsPrompts(config: TavernConfig, profile: LaunchProfile) {
        var candidates = EnvironmentScanner.allBinDirs(repoPath: config.vodkaRepoPath)
            .map { ($0 as NSString).appendingPathComponent("bindings.ini") }
        if !config.dataDirPath.isEmpty {
            candidates.append((config.dataDirPath as NSString).appendingPathComponent("bindings.ini"))
        }
        candidates = candidates.filter { !$0.isEmpty && FileManager.default.fileExists(atPath: $0) }

        let promptValue: String = {
            switch profile.glyphStyle {
            case .auto: return "Auto"
            case .playstation: return "PlayStation"
            case .xbox: return "Xbox"
            case .pcKeys: return "Keys"
            }
        }()

        for path in candidates {
            guard let text = try? String(contentsOfFile: path, encoding: .utf8) else { continue }
            var lines = text.components(separatedBy: .newlines)
            var updated = false
            for i in lines.indices {
                let trim = lines[i].trimmingCharacters(in: .whitespaces)
                if trim.lowercased().hasPrefix("prompts") && trim.contains("=") {
                    lines[i] = "Prompts = \(promptValue)"
                    updated = true
                    break
                }
            }
            if !updated {
                lines.append("Prompts = \(promptValue)")
            }
            try? lines.joined(separator: "\n").write(toFile: path, atomically: true, encoding: .utf8)
        }
    }

    static func screenshotHelperPath() -> String? {
        let fm = FileManager.default
        if let bundled = Bundle.main.executableURL?
            .deletingLastPathComponent()
            .appendingPathComponent("tavern-screenshot-helper").path,
           fm.fileExists(atPath: bundled) {
            return bundled
        }
        let devPath = (FileManager.default.currentDirectoryPath as NSString).appendingPathComponent(".build/release/tavern-screenshot-helper")
        if fm.fileExists(atPath: devPath) { return devPath }
        return nil
    }

    static func launchGame(config: TavernConfig, profile: LaunchProfile) throws {
        let repo = config.vodkaRepoPath
        guard !repo.isEmpty,
              FileManager.default.fileExists(atPath: (repo as NSString).appendingPathComponent("start-macos.sh")) else {
            throw NSError(
                domain: "TavernLaunch",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Select a valid vodka-macos folder in Setup & Update first."]
            )
        }

        syncBindingsPrompts(config: config, profile: profile)

        let script = generateLaunchScript(config: config, profile: profile, includeScreenshotHelper: config.screenshotHotkey.enabled)
        let tmpScript = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tavern-launch-\(UUID().uuidString.prefix(8)).sh")
        try script.write(to: tmpScript, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: tmpScript.path)

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/zsh")
        proc.arguments = [tmpScript.path]
        proc.standardInput = FileHandle.nullDevice
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice
        try proc.run()
        proc.waitUntilExit()
        try? FileManager.default.removeItem(at: tmpScript)
    }

    static func generateLaunchScript(
        config: TavernConfig,
        profile: LaunchProfile,
        includeScreenshotHelper: Bool
    ) -> String {
        let repo = config.vodkaRepoPath
        let env = buildEnvironment(config: config, profile: profile)
        let args = buildCLIArgs(config: config, profile: profile)

        var s = """
        #!/bin/zsh
        export PATH="\(standardPath)"

        # Avoid launching a duplicate instance if already running.
        if pgrep -f "bin/vodka.exe" >/dev/null 2>&1; then
          exit 0
        fi

        ROOT=\(shellQuote(repo))
        cd "$ROOT" || exit 1

        mkdir -p "$ROOT/logs"
        LOG_FILE="$ROOT/logs/run-$(date +%Y%m%d-%H%M%S).txt"
        ln -sfn "$LOG_FILE" "$ROOT/logs/latest.txt"

        env \\
        """
        s += "\n"
        for (k, v) in env {
            s += "  \(k)=\(shellQuote(v)) \\\n"
        }
        s += "  ./start-macos.sh \(args.joined(separator: " ")) \\\n"
        s += "  </dev/null > \"$LOG_FILE\" 2>&1 &\n"
        s += "GAME_PID=$!\n"
        s += "disown \"$GAME_PID\"\n"

        if includeScreenshotHelper, let helper = screenshotHelperPath() {
            let btn = config.screenshotHotkey.buttonId
            let dir = config.screenshotHotkey.saveDirectory
            s += """

            pkill -x tavern-screenshot-helper >/dev/null 2>&1 || true
            \(shellQuote(helper)) "$GAME_PID" \(shellQuote(btn)) \(shellQuote(dir)) "$ROOT/logs/tavern-screenshot.log" </dev/null >/dev/null 2>&1 &
            disown
            """
        }

        s += "\nexit 0\n"
        return s
    }

    static func isGameRunning() -> Bool {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        p.arguments = ["-f", "bin/vodka.exe"]
        p.standardOutput = Pipe()
        p.standardError = Pipe()
        do {
            try p.run()
            p.waitUntilExit()
            return p.terminationStatus == 0
        } catch {
            return false
        }
    }

    static func stopRunningGame() {
        for pattern in ["bin/vodka.exe", "start-macos.sh", "translator.py"] {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/pkill")
            p.arguments = ["-TERM", "-f", pattern]
            p.standardOutput = FileHandle.nullDevice
            p.standardError = FileHandle.nullDevice
            try? p.run()
            p.waitUntilExit()
        }
    }

    /// Runs `./start-macos.sh --play --prewarm` with the active profile, monitors shader translation
    /// and startup pipeline preloading, and automatically closes the prewarmed game once warming completes.
    static func runShaderPrewarm(
        config: TavernConfig,
        profile: LaunchProfile,
        onStage: @escaping @Sendable (String) -> Void,
        onLog: @escaping @Sendable (String) -> Void,
        shouldCancel: @escaping @Sendable () -> Bool
    ) async -> Int32 {
        let repo = config.vodkaRepoPath
        guard !repo.isEmpty else { return -1 }

        syncBindingsPrompts(config: config, profile: profile)
        let envList = buildEnvironment(config: config, profile: profile)
        var envDict = ProcessInfo.processInfo.environment
        envDict["PATH"] = standardPath
        for (k, v) in envList { envDict[k] = v }

        var args = buildCLIArgs(config: config, profile: profile).map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "'")) }
        if !args.contains("--prewarm") {
            args.append("--prewarm")
        }

        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                onStage("Step 1/2: Translating shaders (this can take several minutes on first run)...")
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: "/bin/bash")
                proc.arguments = ["./start-macos.sh"] + args
                proc.currentDirectoryURL = URL(fileURLWithPath: repo)
                proc.environment = envDict

                let pipe = Pipe()
                proc.standardOutput = pipe
                proc.standardError = pipe

                var gameLogPath: String?
                var prepFinished = false
                var autoClosed = false
                let lock = NSLock()

                let handle = pipe.fileHandleForReading
                handle.readabilityHandler = { fh in
                    let data = fh.availableData
                    guard !data.isEmpty, let chunk = String(data: data, encoding: .utf8) else { return }
                    onLog(chunk)
                    lock.lock()
                    if chunk.contains("Shader preparation finished") {
                        prepFinished = true
                        onStage("Step 2/2: Preloading Metal pipelines — will auto-close once warm...")
                    }
                    if let range = chunk.range(of: "check this log: ") {
                        let tail = chunk[range.upperBound...]
                        let path = tail.split(whereSeparator: \.isNewline).first.map(String.init)?
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        if let path, !path.isEmpty {
                            gameLogPath = path
                        }
                    }
                    lock.unlock()
                }

                do {
                    try proc.run()
                } catch {
                    onLog("\nFailed to start prewarm: \(error.localizedDescription)\n")
                    continuation.resume(returning: -1)
                    return
                }

                // Poll log & cancel state gently while prewarm runs
                while proc.isRunning {
                    if shouldCancel() {
                        onLog("\nPrewarm cancelled by user.\n")
                        proc.terminate()
                        stopRunningGame()
                        break
                    }

                    lock.lock()
                    let currentLog = gameLogPath
                    let didFinishPrep = prepFinished
                    lock.unlock()

                    if didFinishPrep, let logPath = currentLog,
                       let logText = try? String(contentsOfFile: logPath, encoding: .utf8) {
                        let lowered = logText.lowercased()
                        if lowered.contains("kept_preloaded")
                            || lowered.contains("pipeline cache ready")
                            || lowered.contains("first present")
                            || lowered.contains("presents_landed") {
                            onStage("Pipelines warm — flushing cache and auto-closing...")
                            onLog("\n→ Pipeline preloading complete! Flushing cache and closing prewarm process...\n")
                            Thread.sleep(forTimeInterval: 3.0)
                            autoClosed = true
                            stopRunningGame()
                            proc.terminate()
                            break
                        }
                    }
                    Thread.sleep(forTimeInterval: 1.5)
                }

                proc.waitUntilExit()
                handle.readabilityHandler = nil
                continuation.resume(returning: autoClosed ? 0 : proc.terminationStatus)
            }
        }
    }

    static func shellQuote(_ value: String) -> String {
        let escaped = value.replacingOccurrences(of: "'", with: "'\\''")
        return "'\(escaped)'"
    }
}
