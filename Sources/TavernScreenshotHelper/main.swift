import AppKit
import Foundation
import GameController

/// Ultra-lightweight, event-driven screenshot daemon launched by Tavern alongside the game.
/// Supports PlayStation, Xbox, Nintendo Switch Pro, and generic controllers with any user-chosen
/// button, triggers CleanShot X (if running) or native macOS screencapture, and exits cleanly
/// the instant the watched game PID terminates.
///
/// Usage:
///   tavern-screenshot-helper <watch_pid> <button_id> <screenshot_dir> <log_path>
///
/// Supported button_id values:
///   home | options | menu | touchpad | l3 | r3 | l1 | r1 | paddle1 | paddle2 | paddle3 | paddle4

@MainActor
final class ScreenshotDaemon: NSObject {
    private let watchPid: pid_t
    private let buttonId: String
    private let screenshotDir: String
    private let logPath: String
    private var lastShotTime: TimeInterval = 0
    private var procSource: DispatchSourceProcess?

    init(watchPid: pid_t, buttonId: String, screenshotDir: String, logPath: String) {
        self.watchPid = watchPid
        self.buttonId = buttonId.lowercased()
        self.screenshotDir = screenshotDir
        self.logPath = logPath
        super.init()
    }

    private func log(_ msg: String) {
        let line = "[\(ISO8601DateFormatter().string(from: Date()))] \(msg)\n"
        guard let data = line.data(using: .utf8) else { return }
        if FileManager.default.fileExists(atPath: logPath),
           let fh = FileHandle(forWritingAtPath: logPath) {
            fh.seekToEndOfFile()
            fh.write(data)
            try? fh.close()
        } else {
            try? FileManager.default.createDirectory(
                at: URL(fileURLWithPath: logPath).deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try? data.write(to: URL(fileURLWithPath: logPath))
        }
    }

    func start() {
        log("started (pid=\(watchPid), button=\(buttonId), dir=\(screenshotDir))")
        GCController.shouldMonitorBackgroundEvents = true

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(controllerConnected(_:)),
            name: .GCControllerDidConnect,
            object: nil
        )

        for controller in GCController.controllers() {
            attach(controller)
        }
        GCController.startWirelessControllerDiscovery(completionHandler: nil)

        if watchPid > 0 {
            if kill(watchPid, 0) != 0 {
                log("watched pid \(watchPid) already exited; quitting")
                NSApp.terminate(nil)
                return
            }
            let src = DispatchSource.makeProcessSource(identifier: watchPid, eventMask: .exit, queue: .main)
            src.setEventHandler { [weak self] in
                self?.log("game pid \(self?.watchPid ?? 0) exited; quitting")
                NSApp.terminate(nil)
            }
            src.resume()
            procSource = src
        }
    }

    @objc private func controllerConnected(_ note: Notification) {
        guard let controller = note.object as? GCController else { return }
        attach(controller)
    }

    private func resolveButton(on controller: GCController) -> GCControllerButtonInput? {
        guard let gp = controller.extendedGamepad else { return nil }
        switch buttonId {
        case "home":
            return gp.buttonHome
        case "options", "share", "view", "back":
            return gp.buttonOptions
        case "menu", "start":
            return gp.buttonMenu
        case "touchpad":
            if let ds = controller.extendedGamepad as? GCDualSenseGamepad {
                return ds.touchpadButton
            }
            if let ds4 = controller.extendedGamepad as? GCDualShockGamepad {
                return ds4.touchpadButton
            }
            return gp.buttonOptions
        case "l3":
            return gp.leftThumbstickButton
        case "r3":
            return gp.rightThumbstickButton
        case "l1", "lb":
            return gp.leftShoulder
        case "r1", "rb":
            return gp.rightShoulder
        case "paddle1":
            return (gp as? GCXboxGamepad)?.paddleButton1
        case "paddle2":
            return (gp as? GCXboxGamepad)?.paddleButton2
        case "paddle3":
            return (gp as? GCXboxGamepad)?.paddleButton3
        case "paddle4":
            return (gp as? GCXboxGamepad)?.paddleButton4
        default:
            return gp.buttonHome
        }
    }

    private func attach(_ controller: GCController) {
        let name = controller.vendorName ?? "Controller"
        guard let button = resolveButton(on: controller) else {
            log("controller '\(name)' does not expose button '\(buttonId)'")
            return
        }
        log("attached '\(buttonId)' on '\(name)'")
        button.pressedChangedHandler = { [weak self] _, _, pressed in
            guard pressed else { return }
            DispatchQueue.main.async {
                self?.triggerScreenshot(source: name)
            }
        }
    }

    private func triggerScreenshot(source: String) {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastShotTime >= 0.8 else { return }
        lastShotTime = now

        let cleanShotRunning = !NSRunningApplication
            .runningApplications(withBundleIdentifier: "pl.maketheweb.cleanshotx")
            .isEmpty

        if cleanShotRunning, let url = URL(string: "cleanshot://capture-fullscreen") {
            let cfg = NSWorkspace.OpenConfiguration()
            cfg.activates = false
            cfg.addsToRecentItems = false
            NSWorkspace.shared.open(url, configuration: cfg) { [weak self] _, error in
                DispatchQueue.main.async {
                    if let error = error {
                        self?.log("CleanShot failed (\(error.localizedDescription)); fallback to screencapture")
                        self?.runNativeScreencapture()
                    } else {
                        self?.log("captured via CleanShot X (\(source) / \(self?.buttonId ?? ""))")
                    }
                }
            }
        } else {
            log("captured via screencapture (\(source) / \(buttonId))")
            runNativeScreencapture()
        }
    }

    private func runNativeScreencapture() {
        try? FileManager.default.createDirectory(atPath: screenshotDir, withIntermediateDirectories: true)
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
        let outPath = (screenshotDir as NSString).appendingPathComponent("Tavern \(df.string(from: Date())).png")
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        proc.arguments = ["-x", outPath]
        try? proc.run()
    }
}

@main
struct Entry {
    @MainActor
    static func main() {
        let args = CommandLine.arguments
        let watchPid: pid_t = args.count > 1 ? (pid_t(args[1]) ?? 0) : 0
        let buttonId = args.count > 2 ? args[2] : "home"
        let screenshotDir = args.count > 3
            ? args[3]
            : (NSHomeDirectory() as NSString).appendingPathComponent("Desktop/Screenshots")
        let logPath = args.count > 4
            ? args[4]
            : "/tmp/tavern-screenshot.log"

        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)

        let daemon = ScreenshotDaemon(
            watchPid: watchPid,
            buttonId: buttonId,
            screenshotDir: screenshotDir,
            logPath: logPath
        )
        daemon.start()
        withExtendedLifetime(daemon) {
            app.run()
        }
    }
}
