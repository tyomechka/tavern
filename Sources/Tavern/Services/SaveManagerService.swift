import Foundation

enum SaveManagerService {
    static var backupsRoot: String {
        "\(NSHomeDirectory())/.cache/vodka-macos/tavern-save-backups"
    }

    static func resolveSaveDirectory(dataDirPath: String) -> String {
        let fm = FileManager.default
        let base = dataDirPath.isEmpty
            ? "\(NSHomeDirectory())/.cache/vodka-macos/data"
            : dataDirPath

        let direct = (base as NSString).appendingPathComponent("7952987A/saves")
        if fm.fileExists(atPath: direct) { return direct }

        // Search inside base for any folder named "saves"
        if let enumerator = fm.enumerator(atPath: base) {
            while let rel = enumerator.nextObject() as? String {
                if rel.hasSuffix("/saves") || rel == "saves" {
                    return (base as NSString).appendingPathComponent(rel)
                }
            }
        }
        return direct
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

    static func createBackup(saveDir: String, label: String? = nil) async throws -> SaveBackupEntry {
        let fm = FileManager.default
        guard fm.fileExists(atPath: saveDir) else {
            throw NSError(domain: "TavernSaves", code: 1, userInfo: [NSLocalizedDescriptionKey: "Save folder does not exist yet: \(saveDir)"])
        }
        try fm.createDirectory(atPath: backupsRoot, withIntermediateDirectories: true)

        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let suffix = label?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
            ? "-\(label!.replacingOccurrences(of: " ", with: "_"))"
            : ""
        let filename = "saves-\(df.string(from: Date()))\(suffix).zip"
        let outPath = (backupsRoot as NSString).appendingPathComponent(filename)

        let res = await GitSyncService.runCapture(
            executable: "/usr/bin/ditto",
            arguments: ["-c", "-k", "--sequesterRsrc", "--keepParent", saveDir, outPath]
        )
        guard res.exitCode == 0 else {
            throw NSError(domain: "TavernSaves", code: 2, userInfo: [NSLocalizedDescriptionKey: "Backup failed: \(res.output)"])
        }

        let attrs = (try? fm.attributesOfItem(atPath: outPath)) ?? [:]
        let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
        return SaveBackupEntry(id: outPath, name: filename, path: outPath, createdAt: Date(), sizeBytes: size)
    }

    static func restoreBackup(_ backup: SaveBackupEntry, toSaveDir saveDir: String) async throws {
        let fm = FileManager.default
        // Safety snapshot of current saves before overwriting
        if fm.fileExists(atPath: saveDir) {
            _ = try? await createBackup(saveDir: saveDir, label: "pre-restore")
        }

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

        let extractedSaves = stage.appendingPathComponent("saves")
        let source = fm.fileExists(atPath: extractedSaves.path) ? extractedSaves : stage
        try fm.createDirectory(atPath: (saveDir as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        if fm.fileExists(atPath: saveDir) {
            try fm.removeItem(atPath: saveDir)
        }
        try fm.copyItem(at: source, to: URL(fileURLWithPath: saveDir))
    }

    static func deleteBackup(_ backup: SaveBackupEntry) throws {
        try FileManager.default.trashItem(at: URL(fileURLWithPath: backup.path), resultingItemURL: nil)
    }
}
