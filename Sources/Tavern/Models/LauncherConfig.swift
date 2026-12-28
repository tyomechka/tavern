import Foundation

struct LaunchProfile: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String

    // Core Display & Preset
    var consolePreset: ConsolePreset = .seriesX
    var resolution: OutputResolution = .p1080
    var customResolution: String = "3440x1440"
    var renderScale: Double = 0.6667
    var drawDistance: Int = 100
    var ramProfile: RamProfileOption = .auto
    var lowMemory: Bool = false
    var fpsCap: Int = 30
    var vsync: Bool = true
    var borderless: Bool = false
    var noLetterbox: Bool = false
    var selective: Bool = true
    var perfOverlay: Bool = false

    // Upscaling & Frame Generation
    var metal4: Bool = true
    var upscaler: UpscalerMode = .fullRG
    var fsr4SourcePath: String = ""
    var frameGen: FrameGenMode = .redstone3x
    var redstonePacingHz: Int = 120
    var redstoneHairGuard: Bool = true

    // Latency & Input
    var antiLag: Bool = true
    var freshInput: Bool = true
    var glyphStyle: GlyphStyle = .auto
    var inputMode: InputSourceMode = .both
    var dualSenseTriggers: Bool = true
    var dualSenseTriggerStrength: Int = 0 // 0 = default/auto, 1..8 = scale
    var dualSenseLightbar: Bool = true
    var dualSenseTouchpad: Bool = true
    var panelKey: String = "F10"

    // Audio & macOS Session QoL
    var forceStereoAudio: Bool = false
    var keepAwake: Bool = true

    // Performance Pack (Opt-in)
    var halvesLocalKnown: Bool = true
    var ldsWaits: Bool = true
    var guardedSelects: Bool = true
    var rayBinOpt: Bool = true
    var agxFastValu: Bool = true
    var deadBarriers: Bool = true
    var bitcodePasses: Bool = true // TWIN_STRIPS, CLAMP_HOIST, JOIN_EDGES
    var tempoRT: Bool = true
    var tempoPack: Bool = true
    var tequilaShaders: Bool = true
    var macosCoreOptimizations: Bool = true // HEAP_DIRECT, OBJECT_DIRECT, FAST_WAIT, RT_REUSE/COPIES/SPECIALIZE/VERTEX_COPY, TBDR_DISCARD, etc.

    // Visual Fixes & Quality
    var conservativeGrid: Bool = true
    var wireFix: Bool = true
    var fullSunShadows: Bool = true
    var waterReflectFix: Bool = false
    var fidelityRT: Bool = false
    var lightLimits: Bool = false
    var depth16Bias: Bool = false
    var weatherFix: Bool = true
    var sharperTextures: Bool = true
    var sunShadowDistance: Double = 2.0
    var sunShadowSharpness: Double = 4.0
    var anisotropy: Int = 16

    // HDR
    var hdrEnabled: Bool = true
    var hdrMaxNits: Int = 600
    var hdrPaperWhite: Int = 200

    // Owned store add-on entitlements (LARP_OWNED)
    var enableAddon1: Bool = true // 9PN4LLBR8RCH
    var enableAddon2: Bool = true // 9PLVSSH8849X
    var ownedEntitlements: String = ""

    // Experimental flag overrides (env KEY -> VALUE)
    var experimentalOverrides: [String: String] = [:]

    // Raw extra env vars (one KEY=VALUE per line)
    var customEnvLines: String = ""

    enum CodingKeys: String, CodingKey {
        case id, name, consolePreset, resolution, customResolution, renderScale, drawDistance, ramProfile, lowMemory, fpsCap, vsync, borderless, noLetterbox, selective, perfOverlay
        case metal4, upscaler, fsr4SourcePath, frameGen, redstonePacingHz, redstoneHairGuard
        case antiLag, freshInput, glyphStyle, inputMode, dualSenseTriggers, dualSenseTriggerStrength, dualSenseLightbar, dualSenseTouchpad, panelKey
        case forceStereoAudio, keepAwake
        case halvesLocalKnown, ldsWaits, guardedSelects, rayBinOpt, agxFastValu, deadBarriers, bitcodePasses, tempoRT, tempoPack, tequilaShaders, macosCoreOptimizations
        case conservativeGrid, wireFix, fullSunShadows, waterReflectFix, fidelityRT, lightLimits, depth16Bias, weatherFix, sharperTextures, sunShadowDistance, sunShadowSharpness, anisotropy
        case hdrEnabled, hdrMaxNits, hdrPaperWhite, enableAddon1, enableAddon2, ownedEntitlements, experimentalOverrides, customEnvLines
    }

    init(name: String) {
        self.name = name
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Profile"
        consolePreset = try c.decodeIfPresent(ConsolePreset.self, forKey: .consolePreset) ?? .seriesX
        resolution = try c.decodeIfPresent(OutputResolution.self, forKey: .resolution) ?? .p1080
        customResolution = try c.decodeIfPresent(String.self, forKey: .customResolution) ?? "3440x1440"
        renderScale = try c.decodeIfPresent(Double.self, forKey: .renderScale) ?? 0.6667
        drawDistance = try c.decodeIfPresent(Int.self, forKey: .drawDistance) ?? 100
        ramProfile = try c.decodeIfPresent(RamProfileOption.self, forKey: .ramProfile) ?? .auto
        lowMemory = try c.decodeIfPresent(Bool.self, forKey: .lowMemory) ?? false
        fpsCap = try c.decodeIfPresent(Int.self, forKey: .fpsCap) ?? 30
        vsync = try c.decodeIfPresent(Bool.self, forKey: .vsync) ?? true
        borderless = try c.decodeIfPresent(Bool.self, forKey: .borderless) ?? false
        noLetterbox = try c.decodeIfPresent(Bool.self, forKey: .noLetterbox) ?? false
        selective = try c.decodeIfPresent(Bool.self, forKey: .selective) ?? true
        perfOverlay = try c.decodeIfPresent(Bool.self, forKey: .perfOverlay) ?? false
        metal4 = try c.decodeIfPresent(Bool.self, forKey: .metal4) ?? true
        upscaler = try c.decodeIfPresent(UpscalerMode.self, forKey: .upscaler) ?? .fullRG
        fsr4SourcePath = try c.decodeIfPresent(String.self, forKey: .fsr4SourcePath) ?? ""
        frameGen = try c.decodeIfPresent(FrameGenMode.self, forKey: .frameGen) ?? .redstone3x
        redstonePacingHz = try c.decodeIfPresent(Int.self, forKey: .redstonePacingHz) ?? 120
        redstoneHairGuard = try c.decodeIfPresent(Bool.self, forKey: .redstoneHairGuard) ?? true
        antiLag = try c.decodeIfPresent(Bool.self, forKey: .antiLag) ?? true
        freshInput = try c.decodeIfPresent(Bool.self, forKey: .freshInput) ?? true
        glyphStyle = try c.decodeIfPresent(GlyphStyle.self, forKey: .glyphStyle) ?? .auto
        inputMode = try c.decodeIfPresent(InputSourceMode.self, forKey: .inputMode) ?? .both
        dualSenseTriggers = try c.decodeIfPresent(Bool.self, forKey: .dualSenseTriggers) ?? true
        dualSenseTriggerStrength = try c.decodeIfPresent(Int.self, forKey: .dualSenseTriggerStrength) ?? 0
        dualSenseLightbar = try c.decodeIfPresent(Bool.self, forKey: .dualSenseLightbar) ?? true
        dualSenseTouchpad = try c.decodeIfPresent(Bool.self, forKey: .dualSenseTouchpad) ?? true
        panelKey = try c.decodeIfPresent(String.self, forKey: .panelKey) ?? "F10"
        forceStereoAudio = try c.decodeIfPresent(Bool.self, forKey: .forceStereoAudio) ?? false
        keepAwake = try c.decodeIfPresent(Bool.self, forKey: .keepAwake) ?? true
        halvesLocalKnown = try c.decodeIfPresent(Bool.self, forKey: .halvesLocalKnown) ?? true
        ldsWaits = try c.decodeIfPresent(Bool.self, forKey: .ldsWaits) ?? true
        guardedSelects = try c.decodeIfPresent(Bool.self, forKey: .guardedSelects) ?? true
        rayBinOpt = try c.decodeIfPresent(Bool.self, forKey: .rayBinOpt) ?? true
        agxFastValu = try c.decodeIfPresent(Bool.self, forKey: .agxFastValu) ?? true
        deadBarriers = try c.decodeIfPresent(Bool.self, forKey: .deadBarriers) ?? true
        bitcodePasses = try c.decodeIfPresent(Bool.self, forKey: .bitcodePasses) ?? true
        tempoRT = try c.decodeIfPresent(Bool.self, forKey: .tempoRT) ?? true
        tempoPack = try c.decodeIfPresent(Bool.self, forKey: .tempoPack) ?? true
        tequilaShaders = try c.decodeIfPresent(Bool.self, forKey: .tequilaShaders) ?? true
        macosCoreOptimizations = try c.decodeIfPresent(Bool.self, forKey: .macosCoreOptimizations) ?? true
        conservativeGrid = try c.decodeIfPresent(Bool.self, forKey: .conservativeGrid) ?? true
        wireFix = try c.decodeIfPresent(Bool.self, forKey: .wireFix) ?? true
        fullSunShadows = try c.decodeIfPresent(Bool.self, forKey: .fullSunShadows) ?? true
        waterReflectFix = try c.decodeIfPresent(Bool.self, forKey: .waterReflectFix) ?? false
        fidelityRT = try c.decodeIfPresent(Bool.self, forKey: .fidelityRT) ?? false
        lightLimits = try c.decodeIfPresent(Bool.self, forKey: .lightLimits) ?? false
        depth16Bias = try c.decodeIfPresent(Bool.self, forKey: .depth16Bias) ?? false
        weatherFix = try c.decodeIfPresent(Bool.self, forKey: .weatherFix) ?? true
        sharperTextures = try c.decodeIfPresent(Bool.self, forKey: .sharperTextures) ?? true
        sunShadowDistance = try c.decodeIfPresent(Double.self, forKey: .sunShadowDistance) ?? 2.0
        sunShadowSharpness = try c.decodeIfPresent(Double.self, forKey: .sunShadowSharpness) ?? 4.0
        anisotropy = try c.decodeIfPresent(Int.self, forKey: .anisotropy) ?? 16
        hdrEnabled = try c.decodeIfPresent(Bool.self, forKey: .hdrEnabled) ?? true
        hdrMaxNits = try c.decodeIfPresent(Int.self, forKey: .hdrMaxNits) ?? 600
        hdrPaperWhite = try c.decodeIfPresent(Int.self, forKey: .hdrPaperWhite) ?? 200
        enableAddon1 = try c.decodeIfPresent(Bool.self, forKey: .enableAddon1) ?? true
        enableAddon2 = try c.decodeIfPresent(Bool.self, forKey: .enableAddon2) ?? true
        ownedEntitlements = try c.decodeIfPresent(String.self, forKey: .ownedEntitlements) ?? ""
        experimentalOverrides = try c.decodeIfPresent([String: String].self, forKey: .experimentalOverrides) ?? [:]
        customEnvLines = try c.decodeIfPresent(String.self, forKey: .customEnvLines) ?? ""
    }

    static func recommendedClean() -> LaunchProfile {
        var p = LaunchProfile(name: "Balanced Series X (Recommended)")
        p.consolePreset = .seriesX
        p.resolution = .p1080
        p.renderScale = 0.6667
        p.fpsCap = 30
        p.frameGen = .redstone3x
        p.hdrEnabled = true
        return p
    }

    static func ps5ProShowcase() -> LaunchProfile {
        var p = LaunchProfile(name: "PS5 Pro Showcase")
        p.consolePreset = .ps5Pro
        p.resolution = .p1080
        p.renderScale = 0.6667
        p.fpsCap = 30
        p.frameGen = .redstone3x
        p.hdrEnabled = true
        return p
    }

    static func seriesSPerformance() -> LaunchProfile {
        var p = LaunchProfile(name: "Series S Smooth")
        p.consolePreset = .seriesS
        p.resolution = .p1080
        p.renderScale = 0.6667
        p.fpsCap = 60
        p.frameGen = .metalfx2x
        p.fullSunShadows = false
        p.sharperTextures = false
        p.hdrEnabled = false
        return p
    }

    static func safeStock() -> LaunchProfile {
        var p = LaunchProfile(name: "Stock Safe Mode")
        p.consolePreset = .seriesX
        p.resolution = .p1080
        p.renderScale = 0.6667
        p.fpsCap = 30
        p.frameGen = .metalfx2x
        p.upscaler = .off
        p.metal4 = false
        p.antiLag = false
        p.halvesLocalKnown = false
        p.ldsWaits = false
        p.guardedSelects = false
        p.rayBinOpt = false
        p.agxFastValu = false
        p.deadBarriers = false
        p.bitcodePasses = false
        p.tempoRT = false
        p.tempoPack = false
        p.tequilaShaders = false
        p.conservativeGrid = false
        p.wireFix = false
        p.fullSunShadows = false
        p.weatherFix = false
        p.sharperTextures = false
        p.hdrEnabled = false
        return p
    }
}

struct ScreenshotHotkeyConfig: Codable, Equatable {
    var enabled: Bool = true
    var controllerKind: ControllerKind = .playstation
    var buttonId: String = "home"
    var saveDirectory: String = (NSHomeDirectory() as NSString).appendingPathComponent("Desktop/Screenshots")
}

struct TavernConfig: Codable, Equatable {
    var vodkaRepoPath: String = ""
    var gameFilesPath: String = ""
    var dataDirPath: String = ""
    var customWinePath: String = ""
    var customGPTKPath: String = ""
    var customHeroImagePath: String = ""
    var autoCloseOnLaunch: Bool = true
    var screenshotHotkey: ScreenshotHotkeyConfig = ScreenshotHotkeyConfig()
    var activeProfileId: UUID
    var profiles: [LaunchProfile]

    enum CodingKeys: String, CodingKey {
        case vodkaRepoPath, gameFilesPath, dataDirPath, customWinePath, customGPTKPath
        case customHeroImagePath, autoCloseOnLaunch, screenshotHotkey, activeProfileId, profiles
    }

    init(
        vodkaRepoPath: String = "",
        gameFilesPath: String = "",
        dataDirPath: String = "",
        customWinePath: String = "",
        customGPTKPath: String = "",
        customHeroImagePath: String = "",
        autoCloseOnLaunch: Bool = true,
        screenshotHotkey: ScreenshotHotkeyConfig = ScreenshotHotkeyConfig(),
        activeProfileId: UUID,
        profiles: [LaunchProfile]
    ) {
        self.vodkaRepoPath = vodkaRepoPath
        self.gameFilesPath = gameFilesPath
        self.dataDirPath = dataDirPath
        self.customWinePath = customWinePath
        self.customGPTKPath = customGPTKPath
        self.customHeroImagePath = customHeroImagePath
        self.autoCloseOnLaunch = autoCloseOnLaunch
        self.screenshotHotkey = screenshotHotkey
        self.activeProfileId = activeProfileId
        self.profiles = profiles
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        vodkaRepoPath = try c.decodeIfPresent(String.self, forKey: .vodkaRepoPath) ?? ""
        gameFilesPath = try c.decodeIfPresent(String.self, forKey: .gameFilesPath) ?? ""
        dataDirPath = try c.decodeIfPresent(String.self, forKey: .dataDirPath) ?? ""
        customWinePath = try c.decodeIfPresent(String.self, forKey: .customWinePath) ?? ""
        customGPTKPath = try c.decodeIfPresent(String.self, forKey: .customGPTKPath) ?? ""
        customHeroImagePath = try c.decodeIfPresent(String.self, forKey: .customHeroImagePath) ?? ""
        autoCloseOnLaunch = try c.decodeIfPresent(Bool.self, forKey: .autoCloseOnLaunch) ?? true
        screenshotHotkey = try c.decodeIfPresent(ScreenshotHotkeyConfig.self, forKey: .screenshotHotkey) ?? ScreenshotHotkeyConfig()
        let decodedProfiles = try c.decodeIfPresent([LaunchProfile].self, forKey: .profiles) ?? [LaunchProfile.recommendedClean()]
        profiles = decodedProfiles.isEmpty ? [LaunchProfile.recommendedClean()] : decodedProfiles
        activeProfileId = try c.decodeIfPresent(UUID.self, forKey: .activeProfileId) ?? profiles[0].id
    }

    static func makeDefault() -> TavernConfig {
        let rec = LaunchProfile.recommendedClean()
        let ps5 = LaunchProfile.ps5ProShowcase()
        let ss = LaunchProfile.seriesSPerformance()
        let safe = LaunchProfile.safeStock()
        return TavernConfig(
            vodkaRepoPath: "",
            gameFilesPath: "",
            dataDirPath: "",
            customHeroImagePath: "",
            autoCloseOnLaunch: true,
            screenshotHotkey: ScreenshotHotkeyConfig(),
            activeProfileId: ps5.id,
            profiles: [ps5, rec, ss, safe]
        )
    }

    var activeProfile: LaunchProfile {
        get {
            profiles.first(where: { $0.id == activeProfileId }) ?? profiles.first ?? LaunchProfile.recommendedClean()
        }
        set {
            if let idx = profiles.firstIndex(where: { $0.id == newValue.id }) {
                profiles[idx] = newValue
            } else if let idx = profiles.firstIndex(where: { $0.id == activeProfileId }) {
                profiles[idx] = newValue
            }
        }
    }
}
