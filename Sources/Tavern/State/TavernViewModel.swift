import AppKit
import Combine
import Foundation
import GameController
import SwiftUI

final class AtomicFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false
    func set(_ v: Bool) { lock.lock(); value = v; lock.unlock() }
    func get() -> Bool { lock.lock(); defer { lock.unlock() }; return value }
}

@MainActor
final class TavernViewModel: ObservableObject {
    @Published var selectedTab: SidebarTab = .play
    @Published var config: TavernConfig {
        didSet { saveConfig() }
    }
    @Published var envInfo = DetectedEnvironment()
    @Published var hardwareSpecs: MacHardwareSpecs = HardwareAdvisorService.detectCurrentMac()
    @Published var repoStatus = RepoUpdateStatus()
    @Published var viseInfo = ViseInstallInfo()
    @Published var saveBackups: [SaveBackupEntry] = []
    @Published var logs: [LogFileItem] = []
    @Published var selectedLogId: String?
    @Published var selectedLogContent: String = ""

    @Published var isGameRunning: Bool = false
    @Published var isBusy: Bool = false
    @Published var busyLabel: String = ""
    @Published var buildConsoleOutput: String = ""
    @Published var toastMessage: String?
    @Published var toastIsError: Bool = false

    // Shader prewarm state
    @Published var isPrewarming: Bool = false
    @Published var prewarmStage: String = ""
    @Published var prewarmOutput: String = ""
    @Published var prewarmCompleted: Bool = false
    private let prewarmCancelToken = AtomicFlag()

    // Live controller binding & telemetry state
    @Published var isListeningForButton: Bool = false
    @Published var connectedControllerNames: [String] = []
    @Published var connectedControllers: [ConnectedControllerInfo] = []
    private var batteryTimer: Timer?
    private var hadPlayStationConnected: Bool = false

    private static let configURL: URL = {
        let dir = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent(".config/tavern")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("config.json")
    }()

    init() {
        if let data = try? Data(contentsOf: Self.configURL),
           let decoded = try? JSONDecoder().decode(TavernConfig.self, from: data) {
            self.config = decoded
        } else {
            self.config = TavernConfig.makeDefault()
        }
        refreshAll()
        setupControllerDiscovery()
    }

    var activeProfileBinding: Binding<LaunchProfile> {
        Binding(
            get: { self.config.activeProfile },
            set: { self.config.activeProfile = $0 }
        )
    }

    var activeSaveDir: String {
        SaveManagerService.resolveSaveDirectory(dataDirPath: config.dataDirPath)
    }

    var isReadyToPlay: Bool {
        !config.vodkaRepoPath.isEmpty &&
        FileManager.default.fileExists(atPath: (config.vodkaRepoPath as NSString).appendingPathComponent("start-macos.sh"))
    }

    func saveConfig() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? encoder.encode(config) {
            try? data.write(to: Self.configURL, options: .atomic)
        }
    }

    func showToast(_ message: String, isError: Bool = false) {
        toastMessage = message
        toastIsError = isError
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) { [weak self] in
            if self?.toastMessage == message {
                self?.toastMessage = nil
            }
        }
    }

    func refreshAll() {
        let scanned = EnvironmentScanner.scan(currentRepo: config.vodkaRepoPath, currentGame: config.gameFilesPath)
        envInfo = scanned

        if config.vodkaRepoPath.isEmpty, let first = scanned.vodkaRepoCandidates.first {
            config.vodkaRepoPath = first
        }
        if config.gameFilesPath.isEmpty, let first = scanned.gameFilesCandidates.first {
            config.gameFilesPath = first
        }
        if config.dataDirPath.isEmpty, let first = scanned.dataDirCandidates.first {
            config.dataDirPath = first
        }
        if config.activeProfile.fsr4SourcePath.isEmpty, let first = scanned.fsr4SourceCandidates.first {
            var p = config.activeProfile
            p.fsr4SourcePath = first
            config.activeProfile = p
        }

        isGameRunning = LaunchService.isGameRunning()
        refreshMods()
        refreshSaves()
        refreshLogs()
    }

    // MARK: - Launch & Profiles

    func launchGame() {
        do {
            try LaunchService.launchGame(config: config, profile: config.activeProfile)
            if config.autoCloseOnLaunch {
                // Brief moment so launch script finishes detaching cleanly, then exit Tavern to free all RAM/CPU
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    NSApp.terminate(nil)
                }
            } else {
                isGameRunning = true
                showToast("Launching game with '\(config.activeProfile.name)'...")
            }
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
    }

    func saveAsNewProfile(name: String) {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        var copy = config.activeProfile
        copy.id = UUID()
        copy.name = clean
        config.profiles.append(copy)
        config.activeProfileId = copy.id
        showToast("Saved profile '\(clean)'")
    }

    func deleteActiveProfile() {
        guard config.profiles.count > 1 else {
            showToast("Keep at least one launch profile.", isError: true)
            return
        }
        let id = config.activeProfileId
        config.profiles.removeAll { $0.id == id }
        if let first = config.profiles.first {
            config.activeProfileId = first.id
        }
        showToast("Deleted profile")
    }

    func exportQuickLaunchShortcut(appName: String, destination: URL, customIconURL: URL? = nil) {
        do {
            let created = try ShortcutExporter.exportAppBundle(
                appName: appName,
                destinationFolder: destination,
                config: config,
                profile: config.activeProfile,
                customIconURL: customIconURL
            )
            showToast("Created shortcut '\(created.lastPathComponent)'")
            NSWorkspace.shared.activateFileViewerSelecting([created])
        } catch {
            showToast("Shortcut export failed: \(error.localizedDescription)", isError: true)
        }
    }

    func applyRecommendedProfile(_ recommended: LaunchProfile, saveAsNew: Bool) {
        var next = recommended
        if next.fsr4SourcePath.isEmpty, let first = envInfo.fsr4SourceCandidates.first {
            next.fsr4SourcePath = first
        }
        if saveAsNew {
            next.id = UUID()
            config.profiles.append(next)
            config.activeProfileId = next.id
            showToast("Created profile '\(next.name)'")
        } else {
            next.id = config.activeProfile.id
            next.name = config.activeProfile.name
            config.activeProfile = next
            showToast("Applied recommended settings to '\(next.name)'")
        }
    }

    func effectiveEnvDictionary() -> [String: String] {
        var dict: [String: String] = [:]
        for (k, v) in LaunchService.buildEnvironment(config: config, profile: config.activeProfile) {
            dict[k] = v
        }
        return dict
    }

    func setExperimentalOverride(key: String, value: String?) {
        var p = config.activeProfile
        if let value, !value.trimmingCharacters(in: .whitespaces).isEmpty {
            p.experimentalOverrides[key] = value
        } else {
            p.experimentalOverrides.removeValue(forKey: key)
        }
        config.activeProfile = p
    }

    func startShaderPrewarm() {
        guard isReadyToPlay else {
            showToast("Select your vodka-macos and game folders in Setup & Sync first.", isError: true)
            return
        }
        prewarmCancelToken.set(false)
        isPrewarming = true
        prewarmCompleted = false
        prewarmOutput = ""
        prewarmStage = "Starting shader prewarm..."

        let currentConfig = config
        let currentProfile = config.activeProfile
        let cancelToken = prewarmCancelToken
        Task { [weak self] in
            guard let self else { return }
            let vmRef = self
            let rc = await LaunchService.runShaderPrewarm(
                config: currentConfig,
                profile: currentProfile,
                onStage: { stage in
                    Task { @MainActor in vmRef.prewarmStage = stage }
                },
                onLog: { chunk in
                    Task { @MainActor in vmRef.prewarmOutput.append(chunk) }
                },
                shouldCancel: {
                    cancelToken.get()
                }
            )
            self.isPrewarming = false
            self.refreshAll()
            if rc == 0 && !cancelToken.get() {
                self.prewarmCompleted = true
                self.prewarmStage = "Shaders are warm! The prewarm process closed automatically — you can now click PLAY."
                self.showToast("Shaders prewarmed! Ready to click PLAY.")
            } else if cancelToken.get() {
                self.prewarmStage = "Prewarm cancelled."
            } else {
                self.prewarmStage = "Prewarm finished with exit code \(rc). Check output below."
                self.showToast("Prewarm exited with code \(rc)", isError: true)
            }
        }
    }

    func cancelShaderPrewarm() {
        prewarmCancelToken.set(true)
        LaunchService.stopRunningGame()
    }

    func clearShaderCache() {
        let dir = envInfo.shaderCache.cacheDir
        guard !dir.isEmpty else {
            showToast("Shader cache is already empty.")
            return
        }
        let fm = FileManager.default
        var movedAny = false
        for sub in ["shaders", "pipelines"] {
            let full = (dir as NSString).appendingPathComponent(sub)
            if fm.fileExists(atPath: full) {
                try? fm.trashItem(at: URL(fileURLWithPath: full), resultingItemURL: nil)
                movedAny = true
            }
        }
        refreshAll()
        if movedAny {
            showToast("Moved shader & pipeline cache to Trash — click Prewarm Shaders before playing.")
        } else {
            showToast("No cached shaders found to clear.")
        }
    }

    // MARK: - GitHub Sync & Build

    func checkUpstreamUpdates() {
        guard !config.vodkaRepoPath.isEmpty else {
            showToast("Select a vodka-macos checkout first.", isError: true)
            return
        }
        Task {
            isBusy = true
            busyLabel = "Checking GitHub..."
            let status = await GitSyncService.checkStatus(repoPath: config.vodkaRepoPath)
            repoStatus = status
            isBusy = false
            busyLabel = ""
            if let err = status.errorMessage {
                showToast(err, isError: true)
            } else if status.behindCount > 0 {
                showToast("\(status.behindCount) new commit(s) available on upstream main")
            } else {
                showToast("Up to date with vodka-macos main")
            }
        }
    }

    func syncRepoToMain(autoStash: Bool) {
        guard !config.vodkaRepoPath.isEmpty else { return }
        Task { [weak self] in
            guard let self else { return }
            let vmRef = self
            isBusy = true
            busyLabel = "Syncing vodka-macos..."
            buildConsoleOutput = ""
            let rc = await GitSyncService.syncToMain(repoPath: config.vodkaRepoPath, autoStash: autoStash) { chunk in
                Task { @MainActor in vmRef.buildConsoleOutput.append(chunk) }
            }
            repoStatus = await GitSyncService.checkStatus(repoPath: config.vodkaRepoPath)
            isBusy = false
            busyLabel = ""
            if rc == 0 {
                showToast("Synced to latest vodka-macos main! Rebuild host binary to apply.")
            } else {
                showToast("Sync exited with status \(rc). Check build output.", isError: true)
            }
        }
    }

    func cloneFreshRepo(into destination: String) {
        Task { [weak self] in
            guard let self else { return }
            let vmRef = self
            isBusy = true
            busyLabel = "Cloning vodka-macos..."
            buildConsoleOutput = ""
            let rc = await GitSyncService.cloneVodkaMacos(into: destination) { chunk in
                Task { @MainActor in vmRef.buildConsoleOutput.append(chunk) }
            }
            isBusy = false
            busyLabel = ""
            if rc == 0 {
                config.vodkaRepoPath = destination
                refreshAll()
                showToast("Cloned vodka-macos into \(destination)")
            } else {
                showToast("Clone failed (exit \(rc))", isError: true)
            }
        }
    }

    func runBuild(crossArch: Bool = true) {
        guard !config.vodkaRepoPath.isEmpty else {
            showToast("Select or clone a vodka-macos folder first.", isError: true)
            return
        }
        Task { [weak self] in
            guard let self else { return }
            let vmRef = self
            isBusy = true
            busyLabel = crossArch ? "Building CrossArch host..." : "Running setup..."
            buildConsoleOutput = ""
            let rc = await GitSyncService.runSetupBuild(
                repoPath: config.vodkaRepoPath,
                gameDir: config.gameFilesPath,
                crossArch: crossArch
            ) { chunk in
                Task { @MainActor in vmRef.buildConsoleOutput.append(chunk) }
            }
            isBusy = false
            busyLabel = ""
            refreshAll()
            if rc == 0 {
                showToast("Build completed successfully!")
            } else {
                showToast("Build exited with code \(rc). Check output below.", isError: true)
            }
        }
    }

    // MARK: - VISE Mod Manager

    func refreshMods() {
        viseInfo = ViseModService.scan(repoPath: config.vodkaRepoPath)
        Task {
            if let rel = await ViseModService.fetchLatestRelease() {
                viseInfo.latestGitHubVersion = rel.version
                viseInfo.latestBundleURL = rel.downloadURL
            }
        }
    }

    func installOrUpdateVise() {
        guard !config.vodkaRepoPath.isEmpty else {
            showToast("Select a vodka-macos folder first.", isError: true)
            return
        }
        Task { [weak self] in
            guard let self else { return }
            let vmRef = self
            isBusy = true
            busyLabel = "Installing latest VISE..."
            do {
                let ver = try await ViseModService.installLatestVise(repoPath: config.vodkaRepoPath) { msg in
                    Task { @MainActor in vmRef.busyLabel = msg }
                }
                refreshMods()
                showToast("Installed VISE \(ver) successfully!")
            } catch {
                showToast(error.localizedDescription, isError: true)
            }
            isBusy = false
            busyLabel = ""
        }
    }

    func toggleViseCore(_ enable: Bool) {
        do {
            try ViseModService.toggleViseEnabled(binDir: viseInfo.binDir, enable: enable)
            refreshMods()
            showToast(enable ? "VISE enabled" : "VISE disabled")
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
    }

    func toggleMod(_ item: ViseModItem, enable: Bool) {
        do {
            try ViseModService.toggleMod(item, enable: enable)
            refreshMods()
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
    }

    func deleteMod(_ item: ViseModItem) {
        do {
            try ViseModService.deleteMod(item)
            refreshMods()
            showToast("Moved \(item.name) to Trash")
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
    }

    func installModFiles(_ urls: [URL]) {
        guard !viseInfo.binDir.isEmpty else {
            showToast("Select a vodka-macos folder first.", isError: true)
            return
        }
        Task { [weak self] in
            guard let self else { return }
            let vmRef = self
            isBusy = true
            busyLabel = "Installing mod..."
            do {
                if !viseInfo.isInstalled {
                    busyLabel = "VISE not found — installing latest VISE first..."
                    _ = try await ViseModService.installLatestVise(repoPath: config.vodkaRepoPath) { msg in
                        Task { @MainActor in vmRef.busyLabel = msg }
                    }
                }
                var lastMsg = ""
                for u in urls {
                    lastMsg = try await ViseModService.installModFile(from: u, binDir: viseInfo.binDir)
                }
                refreshMods()
                showToast(lastMsg.isEmpty ? "Installed mod(s)" : lastMsg)
            } catch {
                showToast(error.localizedDescription, isError: true)
            }
            isBusy = false
            busyLabel = ""
        }
    }

    // MARK: - Save Manager

    func refreshSaves() {
        saveBackups = SaveManagerService.listBackups()
    }

    func backupSavesNow(label: String? = nil) {
        let dataDir = config.dataDirPath
        Task {
            isBusy = true
            busyLabel = "Backing up saves, storage & settings..."
            do {
                let entry = try await SaveManagerService.createBackup(dataDirPath: dataDir, label: label)
                refreshSaves()
                showToast("Created backup: \(entry.name)")
            } catch {
                showToast(error.localizedDescription, isError: true)
            }
            isBusy = false
            busyLabel = ""
        }
    }

    func restoreSaveBackup(_ entry: SaveBackupEntry) {
        let dataDir = config.dataDirPath
        Task {
            isBusy = true
            busyLabel = "Restoring save backup..."
            do {
                try await SaveManagerService.restoreBackup(entry, dataDirPath: dataDir)
                refreshSaves()
                showToast("Restored \(entry.name) (previous saves auto-backed up)")
            } catch {
                showToast(error.localizedDescription, isError: true)
            }
            isBusy = false
            busyLabel = ""
        }
    }

    func deleteSaveBackup(_ entry: SaveBackupEntry) {
        do {
            try SaveManagerService.deleteBackup(entry)
            refreshSaves()
            showToast("Moved backup to Trash")
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
    }

    // MARK: - Logs

    func refreshLogs() {
        logs = LogService.discoverLogs(repoPath: config.vodkaRepoPath, dataDirPath: config.dataDirPath)
        if selectedLogId == nil || !logs.contains(where: { $0.id == selectedLogId }) {
            selectedLogId = logs.first?.id
        }
        loadSelectedLog()
    }

    func loadSelectedLog() {
        guard let id = selectedLogId else {
            selectedLogContent = ""
            return
        }
        selectedLogContent = LogService.readTail(path: id)
    }

    // MARK: - Live Controller Detection & Button Binder

    private func setupControllerDiscovery() {
        GCController.shouldMonitorBackgroundEvents = true
        NotificationCenter.default.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.updateConnectedControllers() }
        }
        NotificationCenter.default.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.updateConnectedControllers() }
        }
        GCController.startWirelessControllerDiscovery(completionHandler: nil)
        updateConnectedControllers()

        batteryTimer?.invalidate()
        batteryTimer = Timer.scheduledTimer(withTimeInterval: 15.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.updateConnectedControllers() }
        }
    }

    func updateConnectedControllers() {
        let ctrls = GCController.controllers()
        connectedControllerNames = ctrls.map { $0.vendorName ?? "Controller" }
        connectedControllers = ctrls.enumerated().map { idx, c in
            let fullName = c.vendorName ?? "Controller"
            let lower = fullName.lowercased()
            let kind: ControllerKind
            let shortName: String
            if c.extendedGamepad is GCDualSenseGamepad || lower.contains("dualsense") {
                kind = .playstation
                shortName = "DualSense"
            } else if c.extendedGamepad is GCDualShockGamepad || lower.contains("dualshock") || lower.contains("playstation") || lower.contains("sony") {
                kind = .playstation
                shortName = "DualShock"
            } else if c.extendedGamepad is GCXboxGamepad || lower.contains("xbox") {
                kind = .xbox
                shortName = "Xbox"
            } else if lower.contains("switch") || lower.contains("nintendo") || lower.contains("pro controller") {
                kind = .nintendoSwitch
                shortName = "Switch Pro"
            } else {
                kind = .generic
                shortName = fullName.split(separator: " ").first.map(String.init) ?? "Controller"
            }

            var pct: Int? = nil
            var charging = false
            if let bat = c.battery {
                if bat.batteryState != .unknown && bat.batteryLevel >= 0 {
                    pct = max(0, min(100, Int(round(bat.batteryLevel * 100))))
                }
                charging = (bat.batteryState == .charging)
            }
            return ConnectedControllerInfo(
                id: "\(idx)-\(fullName)",
                name: fullName,
                shortName: shortName,
                kind: kind,
                batteryPercent: pct,
                isCharging: charging
            )
        }

        // Auto-enable PlayStation triggers/lightbar & touchpad toggles when a DualSense or DualShock 4 connects
        let hasPSNow = connectedControllers.contains { $0.kind == .playstation }
        if hasPSNow && !hadPlayStationConnected {
            var p = config.activeProfile
            if !p.dualSenseTriggers || !p.dualSenseTouchpad {
                p.dualSenseTriggers = true
                p.dualSenseTouchpad = true
                config.activeProfile = p
                showToast("PlayStation controller connected — enabled PlayStation triggers/lightbar & touchpad")
            }
        }
        hadPlayStationConnected = hasPSNow
    }

    func beginInteractiveButtonBind() {
        updateConnectedControllers()
        guard !GCController.controllers().isEmpty else {
            showToast("Connect a controller first, or choose a button manually from the menu.", isError: true)
            return
        }
        isListeningForButton = true
        for controller in GCController.controllers() {
            guard let gp = controller.extendedGamepad else { continue }
            let map: [(String, GCControllerButtonInput?)] = [
                ("home", gp.buttonHome),
                ("options", gp.buttonOptions),
                ("menu", gp.buttonMenu),
                ("touchpad", (gp as? GCDualSenseGamepad)?.touchpadButton ?? (gp as? GCDualShockGamepad)?.touchpadButton),
                ("l3", gp.leftThumbstickButton),
                ("r3", gp.rightThumbstickButton),
                ("l1", gp.leftShoulder),
                ("r1", gp.rightShoulder),
                ("paddle1", (gp as? GCXboxGamepad)?.paddleButton1),
                ("paddle2", (gp as? GCXboxGamepad)?.paddleButton2)
            ]
            for (btnId, input) in map {
                input?.pressedChangedHandler = { [weak self] _, _, pressed in
                    guard pressed else { return }
                    Task { @MainActor in
                        guard let self, self.isListeningForButton else { return }
                        self.config.screenshotHotkey.buttonId = btnId
                        self.stopInteractiveButtonBind()
                        self.showToast("Bound screenshot button to '\(btnId.uppercased())'")
                    }
                }
            }
        }
    }

    func stopInteractiveButtonBind() {
        isListeningForButton = false
        for controller in GCController.controllers() {
            guard let gp = controller.extendedGamepad else { continue }
            gp.buttonHome?.pressedChangedHandler = nil
            gp.buttonOptions?.pressedChangedHandler = nil
            gp.buttonMenu.pressedChangedHandler = nil
            gp.leftThumbstickButton?.pressedChangedHandler = nil
            gp.rightThumbstickButton?.pressedChangedHandler = nil
            gp.leftShoulder.pressedChangedHandler = nil
            gp.rightShoulder.pressedChangedHandler = nil
            (gp as? GCDualSenseGamepad)?.touchpadButton.pressedChangedHandler = nil
            (gp as? GCDualShockGamepad)?.touchpadButton.pressedChangedHandler = nil
            (gp as? GCXboxGamepad)?.paddleButton1?.pressedChangedHandler = nil
            (gp as? GCXboxGamepad)?.paddleButton2?.pressedChangedHandler = nil
        }
    }
}
