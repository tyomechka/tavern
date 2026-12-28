import Foundation

enum SidebarTab: String, CaseIterable, Identifiable {
    case play = "Play"
    case optimizer = "Mac Optimizer"
    case settings = "Settings"
    case mods = "Mods (VISE)"
    case saves = "Saves"
    case setup = "Setup & Update"
    case logs = "Logs"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .play: return "play.fill"
        case .optimizer: return "cpu.fill"
        case .settings: return "slider.horizontal.3"
        case .mods: return "puzzlepiece.extension.fill"
        case .saves: return "externaldrive.fill"
        case .setup: return "wrench.and.screwdriver.fill"
        case .logs: return "doc.text.magnifyingglass"
        }
    }
}

enum ConsolePreset: String, Codable, CaseIterable, Identifiable {
    case seriesS = "series-s"
    case seriesX = "series-x"
    case ps5Pro = "ps5-pro"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .seriesS: return "Xbox Series S (Fastest)"
        case .seriesX: return "Xbox Series X (Balanced)"
        case .ps5Pro: return "PS5 Pro Preset (Max Visuals)"
        }
    }

    var shortLabel: String {
        switch self {
        case .seriesS: return "Series S"
        case .seriesX: return "Series X"
        case .ps5Pro: return "PS5 Pro"
        }
    }
}

enum OutputResolution: String, Codable, CaseIterable, Identifiable {
    case auto = "auto"
    case p720 = "720p"
    case p1080 = "1080p"
    case qhd = "qhd"
    case uhd4k = "4k"
    case custom = "custom"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .auto: return "Auto (Display)"
        case .p720: return "720p (1280×720)"
        case .p1080: return "1080p (1920×1080)"
        case .qhd: return "1440p (2560×1440)"
        case .uhd4k: return "4K (3840×2160)"
        case .custom: return "Custom (Width×Height)"
        }
    }
}

enum RamProfileOption: String, Codable, CaseIterable, Identifiable {
    case auto = "auto"
    case gb16 = "16"
    case gb24 = "24"
    case full = "full"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .auto: return "Auto (Detect)"
        case .gb16: return "16 GB Unified Memory"
        case .gb24: return "24 GB Unified Memory"
        case .full: return "Full (32+ GB Memory)"
        }
    }
}

enum FrameGenMode: String, Codable, CaseIterable, Identifiable {
    case off = "off"
    case metalfx2x = "metalfx2x"
    case redstone2x = "redstone2x"
    case redstone3x = "redstone3x"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .off: return "Off (Native)"
        case .metalfx2x: return "MetalFX 2× (Built-in)"
        case .redstone2x: return "AMD Redstone 2× (Neural)"
        case .redstone3x: return "AMD Redstone 3× (Neural + Hair Guard)"
        }
    }
}

enum UpscalerMode: String, Codable, CaseIterable, Identifiable {
    case off = "off"
    case fullRG = "full-rg"
    case full = "full"
    case liteRG = "lite-rg"
    case lite = "lite"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .off: return "Off / Default"
        case .fullRG: return "FSR 4 Full + Reactive/Ghosting (Recommended)"
        case .full: return "FSR 4 Full"
        case .liteRG: return "FSR 4 Lite + RG"
        case .lite: return "FSR 4 Lite"
        }
    }
}

enum GlyphStyle: String, Codable, CaseIterable, Identifiable {
    case auto = "auto"
    case playstation = "playstation"
    case xbox = "xbox"
    case pcKeys = "keys"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .auto: return "Auto-Detect"
        case .playstation: return "PlayStation (DualSense / PS)"
        case .xbox: return "Xbox (A / B / X / Y)"
        case .pcKeys: return "PC Keyboard & Mouse Only"
        }
    }
}

enum InputSourceMode: String, Codable, CaseIterable, Identifiable {
    case both = "both"
    case pcOnly = "pc"
    case controllerOnly = "controller"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .both: return "Both (Controller + Keyboard & Mouse)"
        case .pcOnly: return "Keyboard & Mouse Only"
        case .controllerOnly: return "Controller Only"
        }
    }
}

enum ControllerKind: String, Codable, CaseIterable, Identifiable {
    case playstation = "playstation"
    case xbox = "xbox"
    case nintendoSwitch = "switch"
    case generic = "generic"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .playstation: return "PlayStation (DualSense / DualShock 4)"
        case .xbox: return "Xbox (Series X|S / Xbox One / Elite)"
        case .nintendoSwitch: return "Nintendo Switch Pro"
        case .generic: return "Generic / MFi Controller"
        }
    }

    var availableButtons: [ControllerButtonOption] {
        switch self {
        case .playstation:
            return [
                ControllerButtonOption(id: "home", label: "PS Logo Button (Recommended — zero in-game conflict)"),
                ControllerButtonOption(id: "options", label: "Create / Share Button"),
                ControllerButtonOption(id: "touchpad", label: "Touchpad Click"),
                ControllerButtonOption(id: "l3", label: "L3 (Left Stick Click)"),
                ControllerButtonOption(id: "r3", label: "R3 (Right Stick Click)"),
                ControllerButtonOption(id: "l1", label: "L1"),
                ControllerButtonOption(id: "r1", label: "R1")
            ]
        case .xbox:
            return [
                ControllerButtonOption(id: "home", label: "Xbox Guide Button (Recommended)"),
                ControllerButtonOption(id: "options", label: "View Button"),
                ControllerButtonOption(id: "menu", label: "Menu Button"),
                ControllerButtonOption(id: "paddle1", label: "Elite Paddle 1"),
                ControllerButtonOption(id: "paddle2", label: "Elite Paddle 2"),
                ControllerButtonOption(id: "l3", label: "Left Stick Click (LS)"),
                ControllerButtonOption(id: "r3", label: "Right Stick Click (RS)")
            ]
        case .nintendoSwitch:
            return [
                ControllerButtonOption(id: "home", label: "Home Button (Recommended)"),
                ControllerButtonOption(id: "options", label: "Minus (−) Button"),
                ControllerButtonOption(id: "l3", label: "Left Stick Click"),
                ControllerButtonOption(id: "r3", label: "Right Stick Click")
            ]
        case .generic:
            return [
                ControllerButtonOption(id: "home", label: "Home / Guide Button"),
                ControllerButtonOption(id: "options", label: "Select / Back Button"),
                ControllerButtonOption(id: "l3", label: "L3"),
                ControllerButtonOption(id: "r3", label: "R3"),
                ControllerButtonOption(id: "l1", label: "LB / L1"),
                ControllerButtonOption(id: "r1", label: "RB / R1")
            ]
        }
    }
}

struct ControllerButtonOption: Identifiable, Hashable {
    let id: String
    let label: String
}

struct RepoUpdateStatus: Equatable {
    var branch: String = "main"
    var localCommit: String = ""
    var remoteCommit: String = ""
    var behindCount: Int = 0
    var aheadCount: Int = 0
    var hasLocalChanges: Bool = false
    var recentUpstreamCommits: [String] = []
    var lastChecked: Date?
    var errorMessage: String?
}

struct ViseModItem: Identifiable, Hashable {
    enum Category: String {
        case plugin = "Plugin (.asi)"
        case script = "Script (.luau)"
        case nativeMod = "Native Mod"
    }

    let id: String
    let name: String
    let path: String
    let category: Category
    var isEnabled: Bool
}

struct ViseInstallInfo {
    var binDir: String = ""
    var isInstalled: Bool = false
    var isEnabled: Bool = true
    var detectedVersion: String?
    var latestGitHubVersion: String?
    var latestBundleURL: String?
    var pluginsDir: String = ""
    var scriptsDir: String = ""
    var modsDir: String = ""
    var items: [ViseModItem] = []
}

struct SaveBackupEntry: Identifiable, Hashable {
    let id: String
    let name: String
    let path: String
    let createdAt: Date
    let sizeBytes: Int64
}

struct LogFileItem: Identifiable, Hashable {
    let id: String
    let name: String
    let path: String
    let modifiedAt: Date
    let sizeBytes: Int64
    let sourceLabel: String
}

struct ConnectedControllerInfo: Identifiable, Equatable {
    let id: String
    let name: String
    let shortName: String
    let kind: ControllerKind
    let batteryPercent: Int? // 0..100, nil if wired/unknown
    let isCharging: Bool

    var controllerSymbol: String {
        switch kind {
        case .playstation: return "logo.playstation"
        case .xbox: return "logo.xbox"
        case .nintendoSwitch, .generic: return "gamecontroller.fill"
        }
    }

    var batterySymbol: String {
        if isCharging { return "battery.100percent.bolt" }
        guard let pct = batteryPercent else { return "battery.100percent" }
        switch pct {
        case 80...100: return "battery.100percent"
        case 55..<80: return "battery.75percent"
        case 25..<55: return "battery.50percent"
        default: return "battery.25percent"
        }
    }
}
