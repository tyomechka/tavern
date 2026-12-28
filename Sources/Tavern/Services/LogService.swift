import Foundation

enum LogService {
    static func discoverLogs(repoPath: String, dataDirPath: String) -> [LogFileItem] {
        let fm = FileManager.default
        let home = NSHomeDirectory()
        var found: [LogFileItem] = []

        func collect(from dir: String, label: String, limit: Int = 25) {
            guard !dir.isEmpty, let names = try? fm.contentsOfDirectory(atPath: dir) else { return }
            var bucket: [LogFileItem] = []
            for name in names where name.hasSuffix(".log") || name.hasSuffix(".txt") {
                if name == "latest.txt" { continue }
                let full = (dir as NSString).appendingPathComponent(name)
                let attrs = (try? fm.attributesOfItem(atPath: full)) ?? [:]
                let mod = (attrs[.modificationDate] as? Date) ?? Date.distantPast
                let size = (attrs[.size] as? NSNumber)?.int64Value ?? 0
                bucket.append(LogFileItem(id: full, name: name, path: full, modifiedAt: mod, sizeBytes: size, sourceLabel: label))
            }
            bucket.sort { $0.modifiedAt > $1.modifiedAt }
            found.append(contentsOf: bucket.prefix(limit))
        }

        if !repoPath.isEmpty {
            collect(from: (repoPath as NSString).appendingPathComponent("logs"), label: "Launcher")
        }
        collect(from: "\(home)/.cache/vodka-macos/logs", label: "Runtime")
        collect(from: "\(home)/.cache/vodka-macos/translator-comparison/.play", label: "Play")
        if !dataDirPath.isEmpty {
            collect(from: dataDirPath, label: "Data", limit: 10)
        }

        return found.sorted { $0.modifiedAt > $1.modifiedAt }
    }

    static func readTail(path: String, maxBytes: Int = 256_000) -> String {
        guard let fh = FileHandle(forReadingAtPath: path) else {
            return "Unable to open log file."
        }
        defer { try? fh.close() }
        let fileSize = (try? fh.seekToEnd()) ?? 0
        if fileSize > UInt64(maxBytes) {
            try? fh.seek(toOffset: fileSize - UInt64(maxBytes))
            let data = fh.readDataToEndOfFile()
            let text = String(decoding: data, as: UTF8.self)
            return "... (showing last \(maxBytes / 1024) KB of log) ...\n" + text
        } else {
            try? fh.seek(toOffset: 0)
            let data = fh.readDataToEndOfFile()
            return String(decoding: data, as: UTF8.self)
        }
    }
}
