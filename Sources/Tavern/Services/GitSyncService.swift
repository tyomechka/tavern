import Foundation

enum GitSyncService {
    static let upstreamURL = "https://github.com/mathiash98/vodka-macos.git"

    static func runCapture(
        executable: String,
        arguments: [String],
        cwd: String? = nil,
        extraEnv: [String: String] = [:]
    ) async -> (exitCode: Int32, output: String) {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: executable)
                proc.arguments = arguments
                if let cwd, !cwd.isEmpty {
                    proc.currentDirectoryURL = URL(fileURLWithPath: cwd)
                }
                var env = ProcessInfo.processInfo.environment
                env["PATH"] = LaunchService.standardPath
                for (k, v) in extraEnv { env[k] = v }
                proc.environment = env

                let pipe = Pipe()
                proc.standardOutput = pipe
                proc.standardError = pipe
                do {
                    try proc.run()
                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    proc.waitUntilExit()
                    let text = String(data: data, encoding: .utf8) ?? ""
                    continuation.resume(returning: (proc.terminationStatus, text))
                } catch {
                    continuation.resume(returning: (-1, error.localizedDescription))
                }
            }
        }
    }

    static func runStreaming(
        executable: String,
        arguments: [String],
        cwd: String?,
        extraEnv: [String: String] = [:],
        onLine: @escaping @Sendable (String) -> Void
    ) async -> Int32 {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: executable)
                proc.arguments = arguments
                if let cwd, !cwd.isEmpty {
                    proc.currentDirectoryURL = URL(fileURLWithPath: cwd)
                }
                var env = ProcessInfo.processInfo.environment
                env["PATH"] = LaunchService.standardPath
                for (k, v) in extraEnv { env[k] = v }
                proc.environment = env

                let pipe = Pipe()
                proc.standardOutput = pipe
                proc.standardError = pipe

                let handle = pipe.fileHandleForReading
                handle.readabilityHandler = { fh in
                    let data = fh.availableData
                    if !data.isEmpty, let chunk = String(data: data, encoding: .utf8) {
                        onLine(chunk)
                    }
                }

                do {
                    try proc.run()
                    proc.waitUntilExit()
                    handle.readabilityHandler = nil
                    let tail = handle.readDataToEndOfFile()
                    if !tail.isEmpty, let chunk = String(data: tail, encoding: .utf8) {
                        onLine(chunk)
                    }
                    continuation.resume(returning: proc.terminationStatus)
                } catch {
                    handle.readabilityHandler = nil
                    onLine("\nError: \(error.localizedDescription)\n")
                    continuation.resume(returning: -1)
                }
            }
        }
    }

    static func checkStatus(repoPath: String) async -> RepoUpdateStatus {
        var status = RepoUpdateStatus()
        guard !repoPath.isEmpty,
              FileManager.default.fileExists(atPath: (repoPath as NSString).appendingPathComponent(".git")) else {
            status.errorMessage = "Folder is not a git checkout of vodka-macos."
            return status
        }

        let git = "/usr/bin/git"
        let branchRes = await runCapture(executable: git, arguments: ["rev-parse", "--abbrev-ref", "HEAD"], cwd: repoPath)
        status.branch = branchRes.output.trimmingCharacters(in: .whitespacesAndNewlines)

        let headRes = await runCapture(executable: git, arguments: ["rev-parse", "--short", "HEAD"], cwd: repoPath)
        status.localCommit = headRes.output.trimmingCharacters(in: .whitespacesAndNewlines)

        let dirtyRes = await runCapture(executable: git, arguments: ["status", "--porcelain"], cwd: repoPath)
        status.hasLocalChanges = !dirtyRes.output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        // Fetch upstream main safely without modifying working tree
        let fetchRes = await runCapture(executable: git, arguments: ["fetch", upstreamURL, "main"], cwd: repoPath)
        if fetchRes.exitCode != 0 {
            status.errorMessage = "Could not reach GitHub (offline or network blocked)."
            status.lastChecked = Date()
            return status
        }

        let remoteRes = await runCapture(executable: git, arguments: ["rev-parse", "--short", "FETCH_HEAD"], cwd: repoPath)
        status.remoteCommit = remoteRes.output.trimmingCharacters(in: .whitespacesAndNewlines)

        let countsRes = await runCapture(
            executable: git,
            arguments: ["rev-list", "--left-right", "--count", "HEAD...FETCH_HEAD"],
            cwd: repoPath
        )
        let parts = countsRes.output.trimmingCharacters(in: .whitespacesAndNewlines).split(whereSeparator: { $0.isWhitespace })
        if parts.count == 2 {
            status.aheadCount = Int(parts[0]) ?? 0
            status.behindCount = Int(parts[1]) ?? 0
        }

        if status.behindCount > 0 {
            let logRes = await runCapture(
                executable: git,
                arguments: ["log", "--oneline", "-n", "12", "HEAD..FETCH_HEAD"],
                cwd: repoPath
            )
            status.recentUpstreamCommits = logRes.output
                .components(separatedBy: .newlines)
                .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        }
        status.lastChecked = Date()
        return status
    }

    static func syncToMain(repoPath: String, autoStash: Bool, onLog: @escaping @Sendable (String) -> Void) async -> Int32 {
        let git = "/usr/bin/git"
        if autoStash {
            onLog("→ Stashing local modifications safely...\n")
            let stash = await runStreaming(
                executable: git,
                arguments: ["stash", "push", "-u", "-m", "Tavern auto-stash before sync"],
                cwd: repoPath,
                onLine: onLog
            )
            if stash != 0 { return stash }
        }
        onLog("→ Fetching mathiash98/vodka-macos main...\n")
        let fetch = await runStreaming(executable: git, arguments: ["fetch", upstreamURL, "main"], cwd: repoPath, onLine: onLog)
        if fetch != 0 { return fetch }

        onLog("→ Fast-forwarding / merging upstream main...\n")
        return await runStreaming(executable: git, arguments: ["merge", "--ff-only", "FETCH_HEAD"], cwd: repoPath, onLine: onLog)
    }

    static func cloneVodkaMacos(into destination: String, onLog: @escaping @Sendable (String) -> Void) async -> Int32 {
        onLog("→ Cloning \(upstreamURL) into \(destination)...\n")
        return await runStreaming(
            executable: "/usr/bin/git",
            arguments: ["clone", "--depth", "1", upstreamURL, destination],
            cwd: nil,
            onLine: onLog
        )
    }

    static func runSetupBuild(
        repoPath: String,
        gameDir: String,
        crossArch: Bool,
        onLog: @escaping @Sendable (String) -> Void
    ) async -> Int32 {
        let flag = crossArch ? "--setup-crossarch" : "--setup"
        onLog("→ Running ./start-macos.sh \(flag)...\n")
        var extra: [String: String] = ["VODKA_CROSSARCH_RELEASE": "1"]
        if !gameDir.isEmpty { extra["VODKA_GAME_DIR"] = gameDir }
        return await runStreaming(
            executable: "/bin/bash",
            arguments: ["./start-macos.sh", flag],
            cwd: repoPath,
            extraEnv: extra,
            onLine: onLog
        )
    }
}
