import Foundation

enum SaveManagerService {
    static var backupsRoot: String {
        "\(NSHomeDirectory())/.cache/vodka-macos/tavern-save-backups"
    }

    /// Resolves the active title profile root (`<LARP_DATA_DIR>/7952987A`), where
    /// `saves/`, `storage/`, and `settings.ini` live.
    static func resolveProfileRoot(dataDirPath: String) -> String {
        let fm = FileManager.default
        let base = dataDirPath.isEmpty
            ? "\(NSHomeDirectory())/.cache/vodka-macos/data"
            : dataDirPath

        let direct = (base as NSString).appendingPathComponent("7952987A")
        if fm.fileExists(atPath: direct) { return direct }

        if let items = try? fm.contentsOfDirectory(atPath: base) {
            for item in items where !item.hasPrefix(".") {
                let full = (base as NSString).appendingPathComponent(item)
                if fm.fileExists(atPath: (full as NSString).appendingPathComponent("saves")) {
                    return full
                }
            }
        }
        return direct
    }

    /// Resolves the real (symlink-dereferenced) `saves/` directory path.
    static func resolveSaveDirectory(dataDirPath: String) -> String {
        let profileRoot = resolveProfileRoot(dataDirPath: dataDirPath)
        let rawSaves = (profileRoot as NSString).appendingPathComponent("saves")
        return URL(fileURLWithPath: rawSaves).resolvingSymlinksInPath().path
    }

    static func listBackups() -> [SaveBackupEntry] {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(atPath: backupsRoot) else { return [] }
        var entries: [SaveBackupEntry] = []
        for name in names where name.hasSuffix(".zip") {
            let full = (backupsRoot as NSString).appendingPathComponent(name)
            let attrs = (try? fm.attributesOfItem(atPath: full)) ?? [:]
            let date = (attrs[.modificationDate] as? Date) ?? Date.distantPast
            let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
            entries.append(SaveBackupEntry(id: full, name: name, path: full, createdAt: date, sizeBytes: size))
        }
        return entries.sorted { $0.createdAt > $1.createdAt }
    }

    /// Archives `saves/`, `storage/`, and `settings.ini` (resolving symlinks cleanly while
    /// skipping `temp/`, crash dumps, and session lock files).
    static func createBackup(dataDirPath: String, label: String? = nil) async throws -> SaveBackupEntry {
        let fm = FileManager.default
        let profileRoot = resolveProfileRoot(dataDirPath: dataDirPath)
        let savesSrc = URL(fileURLWithPath: (profileRoot as NSString).appendingPathComponent("saves")).resolvingSymlinksInPath()
        let storageSrc = URL(fileURLWithPath: (profileRoot as NSString).appendingPathComponent("storage")).resolvingSymlinksInPath()
        let settingsSrc = URL(fileURLWithPath: (profileRoot as NSString).appendingPathComponent("settings.ini")).resolvingSymlinksInPath()

        guard fm.fileExists(atPath: savesSrc.path) || fm.fileExists(atPath: storageSrc.path) || fm.fileExists(atPath: settingsSrc.path) else {
            throw NSError(
                domain: "TavernSaves",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "No save, storage, or settings files found under \(profileRoot)"]
            )
        }

        try fm.createDirectory(atPath: backupsRoot, withIntermediateDirectories: true)

        let stageDir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tavern-backup-stage-\(UUID().uuidString.prefix(8))")
        let bundleRoot = stageDir.appendingPathComponent("7952987A")
        try fm.createDirectory(at: bundleRoot, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: stageDir) }

        if fm.fileExists(atPath: savesSrc.path) {
            try fm.copyItem(at: savesSrc, to: bundleRoot.appendingPathComponent("saves"))
        }
        if fm.fileExists(atPath: storageSrc.path) {
            try fm.copyItem(at: storageSrc, to: bundleRoot.appendingPathComponent("storage"))
        }
        if fm.fileExists(atPath: settingsSrc.path) {
            try fm.copyItem(at: settingsSrc, to: bundleRoot.appendingPathComponent("settings.ini"))
        }

        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let suffix = label?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? "-\(label!.replacingOccurrences(of: " ", with: "_"))"
            : ""
        let filename = "saves-\(df.string(from: Date()))\(suffix).zip"
        let outPath = (backupsRoot as NSString).appendingPathComponent(filename)

        let res = await GitSyncService.runCapture(
            executable: "/usr/bin/ditto",
            arguments: ["-c", "-k", "--sequesterRsrc", "--keepParent", bundleRoot.path, outPath]
        )
        guard res.exitCode == 0 else {
            throw NSError(domain: "TavernSaves", code: 2, userInfo: [NSLocalizedDescriptionKey: "Backup failed: \(res.output)"])
        }

        let attrs = (try? fm.attributesOfItem(atPath: outPath)) ?? [:]
        let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
        return SaveBackupEntry(id: outPath, name: filename, path: outPath, createdAt: Date(), sizeBytes: size)
    }

    /// Restores `saves/`, `storage/`, and `settings.ini` from a backup archive into their
    /// resolved destinations (preserving symlinks like `data-ps5-pro -> data` cleanly).
    static func restoreBackup(_ backup: SaveBackupEntry, dataDirPath: String) async throws {
        let fm = FileManager.default
        let profileRoot = resolveProfileRoot(dataDirPath: dataDirPath)

        // Safety snapshot before overwriting
        _ = try? await createBackup(dataDirPath: dataDirPath, label: "pre-restore")

        let stage = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tavern-restore-\(UUID().uuidString.prefix(8))")
        try fm.createDirectory(at: stage, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: stage) }

        let res = await GitSyncService.runCapture(
            executable: "/usr/bin/ditto",
            arguments: ["-x", "-k", backup.path, stage.path]
        )
        guard res.exitCode == 0 else {
            throw NSError(domain: "TavernSaves", code: 3, userInfo: [NSLocalizedDescriptionKey: "Restore unzip failed: \(res.output)"])
        }

        let nestedRoot = stage.appendingPathComponent("7952987A")
        let sourceRoot = fm.fileExists(atPath: nestedRoot.path) ? nestedRoot : stage

        try fm.createDirectory(atPath: profileRoot, withIntermediateDirectories: true)

        func replaceTarget(src: URL, rawDstPath: String) throws {
            guard fm.fileExists(atPath: src.path) else { return }
            // Resolve symlink target so we overwrite the real folder and keep any symlink intact
            let resolvedDst = URL(fileURLWithPath: rawDstPath).resolvingSymlinksInPath()
            try fm.createDirectory(at: resolvedDst.deletingLastPathComponent(), withIntermediateDirectories: true)
            if fm.fileExists(atPath: resolvedDst.path) {
                try fm.removeItem(at: resolvedDst)
            }
            try fm.copyItem(at: src, to: resolvedDst)
        }

        try replaceTarget(
            src: sourceRoot.appendingPathComponent("saves"),
            rawDstPath: (profileRoot as NSString).appendingPathComponent("saves")
        )
        try replaceTarget(
            src: sourceRoot.appendingPathComponent("storage"),
            rawDstPath: (profileRoot as NSString).appendingPathComponent("storage")
        )
        try replaceTarget(
            src: sourceRoot.appendingPathComponent("settings.ini"),
            rawDstPath: (profileRoot as NSString).appendingPathComponent("settings.ini")
        )
    }

    static func deleteBackup(_ backup: SaveBackupEntry) throws {
        try FileManager.default.trashItem(at: URL(fileURLWithPath: backup.path), resultingItemURL: nil)
    }
}
