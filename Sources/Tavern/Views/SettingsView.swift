import AppKit
import SwiftUI

struct SettingsView: View {
    enum Category: String, CaseIterable, Identifiable {
        case graphics = "Graphics & FG"
        case controls = "Controls & Screenshot"
        case performance = "Perf & Visual Fixes"
        case experimental = "Advanced / Experimental"
        case launcher = "Launcher & Command"
        var id: String { rawValue }
    }

    @EnvironmentObject var vm: TavernViewModel
    @State private var category: Category = .graphics
    @State private var expSearch: String = ""
    @State private var expCategoryFilter: String = "All"

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header + clean category pills
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Settings & Launch Options")
                            .font(.system(size: 22, weight: .bold))
                        Text("Editing profile: \(vm.config.activeProfile.name) — changes save automatically.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(TavernTheme.textSecondary)
                    }
                    Spacer()
                    Button("Reset Profile to Recommended") {
                        var fresh = LaunchProfile.recommendedClean()
                        fresh.id = vm.config.activeProfile.id
                        fresh.name = vm.config.activeProfile.name
                        vm.config.activeProfile = fresh
                        vm.showToast("Reset '\(fresh.name)' to recommended defaults")
                    }
                    .buttonStyle(TavernSecondaryButtonStyle())
                }

                HStack(spacing: 8) {
                    ForEach(Category.allCases) { cat in
                        let selected = category == cat
                        Button {
                            category = cat
                        } label: {
                            Text(cat.rawValue)
                                .font(.system(size: 12.5, weight: selected ? .bold : .medium))
                                .foregroundStyle(selected ? Color.black : TavernTheme.textSecondary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(selected ? TavernTheme.accentYellow : Color.white.opacity(0.06))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 38)
            .padding(.bottom, 16)

            Divider().background(TavernTheme.border)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch category {
                    case .graphics: graphicsSection
                    case .controls: controlsSection
                    case .performance: performanceSection
                    case .experimental: experimentalSection
                    case .launcher: advancedSection
                    }
                }
                .padding(24)
            }
        }
        .background(TavernTheme.bgRoot)
    }

    // MARK: - 1. Graphics & Frame Gen

    private var graphicsSection: some View {
        let p = vm.activeProfileBinding
        return Group {
            TavernCard(title: "Display & Preset", subtitle: "Resolution, render scale, and base FPS cap before frame generation.") {
                VStack(spacing: 12) {
                    labeledRow("Console Preset") {
                        Picker("", selection: p.consolePreset) {
                            ForEach(ConsolePreset.allCases) { Text($0.label).tag($0) }
                        }
                        .labelsHidden()
                        .frame(width: 260)
                    }
                    labeledRow("Output Resolution") {
                        Picker("", selection: p.resolution) {
                            ForEach(OutputResolution.allCases) { Text($0.label).tag($0) }
                        }
                        .labelsHidden()
                        .frame(width: 260)
                    }
                    if p.resolution.wrappedValue == .custom {
                        labeledRow("Custom Width×Height (e.g. 3440x1440)") {
                            TextField("3440x1440", text: p.customResolution)
                                .textFieldStyle(.roundedBorder)
                                .font(.system(size: 12, design: .monospaced))
                                .frame(width: 260)
                        }
                    }
                    labeledRow("Internal Render Scale (\(Int(round(p.renderScale.wrappedValue * 100)))%)") {
                        HStack(spacing: 10) {
                            Slider(value: p.renderScale, in: 0.5...1.0, step: 0.05)
                                .tint(TavernTheme.accentYellow)
                                .frame(width: 190)
                            Button("67%") { p.renderScale.wrappedValue = 0.6667 }
                                .buttonStyle(TavernSecondaryButtonStyle())
                        }
                    }
                    labeledRow("Draw Distance") {
                        Picker("", selection: p.drawDistance) {
                            Text("100% (Default)").tag(100)
                            Text("90%").tag(90)
                            Text("80% (Lighter GPU Load)").tag(80)
                            Text("70% (Max FPS)").tag(70)
                        }
                        .labelsHidden()
                        .frame(width: 260)
                    }
                    labeledRow("Unified Memory Profile") {
                        Picker("", selection: p.ramProfile) {
                            ForEach(RamProfileOption.allCases) { Text($0.label).tag($0) }
                        }
                        .labelsHidden()
                        .frame(width: 260)
                    }
                    labeledRow("Base Render FPS Cap") {
                        Picker("", selection: p.fpsCap) {
                            Text("Uncapped").tag(0)
                            Text("20 FPS").tag(20)
                            Text("30 FPS (Recommended for 3× FG)").tag(30)
                            Text("40 FPS").tag(40)
                            Text("60 FPS").tag(60)
                        }
                        .labelsHidden()
                        .frame(width: 260)
                    }
                    Divider().background(TavernTheme.border)
                    SettingToggleRow("VSync", description: "Synchronizes presentation with display refresh rate to eliminate tearing.", isOn: p.vsync)
                    SettingToggleRow("Borderless Window", description: "Launch in borderless windowed mode.", isOn: p.borderless)
                    SettingToggleRow("Ultrawide: Remove Cutscene Letterbox", description: "Removes black pillarbox/letterbox bars during cutscenes on ultrawide monitors.", badge: "LARP_NO_LETTERBOX", isOn: p.noLetterbox)
                    SettingToggleRow("Low-Memory Safety Mode", description: "Enforces an 8 GiB GPU card budget (recommended only if experiencing out-of-memory stalls on 16 GB Macs).", badge: "--low-memory", isOn: p.lowMemory)
                    SettingToggleRow("Performance Overlay", description: "Show the live FPS, frame-time, and GPU/RAM HUD overlay.", badge: "LARP_PERF_OVERLAY", isOn: p.perfOverlay)
                }
            }

            TavernCard(
                title: "Upscaling & Frame Generation",
                subtitle: "FSR 4 upscaling and AMD Redstone / MetalFX neural frame generation.",
                trailing: vm.envInfo.capabilities.supportsRedstoneFG ? nil : AnyView(
                    StatusPill(text: "Redstone Needs PR #64", color: TavernTheme.warning, icon: "info.circle")
                )
            ) {
                VStack(spacing: 12) {
                    SettingToggleRow("Metal 4 / D3DMetal 4 Pipeline", description: "Enables Metal 4 neural & shader acceleration (required for FSR 4 & Redstone FG on M5).", badge: "D3DM_MTL4", isOn: p.metal4)
                    labeledRow("FSR 4 Upscaler") {
                        Picker("", selection: p.upscaler) {
                            ForEach(UpscalerMode.allCases) { Text($0.label).tag($0) }
                        }
                        .labelsHidden()
                        .frame(width: 310)
                    }
                    labeledRow("Frame Generation Mode") {
                        Picker("", selection: p.frameGen) {
                            ForEach(FrameGenMode.allCases) { Text($0.label).tag($0) }
                        }
                        .labelsHidden()
                        .frame(width: 310)
                    }
                    if p.frameGen.wrappedValue == .redstone2x || p.frameGen.wrappedValue == .redstone3x {
                        labeledRow("Redstone Display Pacing") {
                            Picker("", selection: p.redstonePacingHz) {
                                Text("60 Hz").tag(60)
                                Text("120 Hz (ProMotion Recommended)").tag(120)
                            }
                            .labelsHidden()
                            .frame(width: 260)
                        }
                    }
                    if p.frameGen.wrappedValue == .redstone3x {
                        SettingToggleRow("Silhouette Hair Guard", description: "Prevents background sky/wall leakage and warping around fine hair/head silhouettes during fast camera pans.", badge: "HAIR_GUARD", isOn: p.redstoneHairGuard)
                    }
                }
            }

            TavernCard(title: "HDR Output", subtitle: "High Dynamic Range display tone-mapping for MacBook Pro Liquid Retina XDR & HDR monitors.") {
                VStack(spacing: 10) {
                    SettingToggleRow("Enable HDR", description: "Outputs native HDR via D3DMetal + macOS HDR composite.", badge: "LARP_HDR", isOn: p.hdrEnabled)
                    if p.hdrEnabled.wrappedValue {
                        labeledRow("Peak Brightness (\(p.hdrMaxNits.wrappedValue) nits)") {
                            Stepper("\(p.hdrMaxNits.wrappedValue) nits", value: p.hdrMaxNits, in: 300...1600, step: 100)
                        }
                        labeledRow("Paper White (\(p.hdrPaperWhite.wrappedValue) nits)") {
                            Stepper("\(p.hdrPaperWhite.wrappedValue) nits", value: p.hdrPaperWhite, in: 80...400, step: 20)
                        }
                    }
                }
            }
        }
    }

    // MARK: - 2. Controls, Glyphs & Custom Screenshot Hotkey

    private var controlsSection: some View {
        let p = vm.activeProfileBinding
        return Group {
            TavernCard(
                title: "Input Sources & Button Glyphs",
                subtitle: "Choose whether Keyboard & Mouse, Controller, or Both are active — and which on-screen button prompts the game displays."
            ) {
                VStack(spacing: 12) {
                    labeledRow("Active Input Devices") {
                        Picker("", selection: p.inputMode) {
                            ForEach(InputSourceMode.allCases) { Text($0.label).tag($0) }
                        }
                        .labelsHidden()
                        .frame(width: 310)
                    }
                    labeledRow("On-Screen Button Glyphs") {
                        Picker("", selection: p.glyphStyle) {
                            ForEach(GlyphStyle.allCases) { Text($0.label).tag($0) }
                        }
                        .labelsHidden()
                        .frame(width: 310)
                    }
                    labeledRow("In-Game Settings Menu Key") {
                        Picker("", selection: p.panelKey) {
                            Text("F10 (Default)").tag("F10")
                            Text("F9").tag("F9")
                            Text("F8").tag("F8")
                            Text("F12").tag("F12")
                            Text("Home").tag("Home")
                            Text("Insert").tag("Insert")
                            Text("PgUp").tag("PgUp")
                            Text("PgDn").tag("PgDn")
                        }
                        .labelsHidden()
                        .frame(width: 220)
                    }
                    Divider().background(TavernTheme.border)
                    SettingToggleRow("PlayStation Adaptive Triggers & Haptics", description: "Forwards native DualSense adaptive trigger tension, light bar, and rumble curves (auto-enabled on connect).", badge: "LARP_DS_TRIGGERS", isOn: p.dualSenseTriggers)
                    if p.dualSenseTriggers.wrappedValue {
                        labeledRow("DualSense Trigger Strength") {
                            Picker("", selection: p.dualSenseTriggerStrength) {
                                Text("Default (Game Controlled)").tag(0)
                                ForEach(1...8, id: \.self) { level in
                                    Text("Level \(level) / 8").tag(level)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 220)
                        }
                    }
                    SettingToggleRow("PlayStation Controller Lightbar", description: "Syncs DualSense / DualShock 4 lightbar colors with in-game states.", badge: "LARP_DS_LIGHTBAR", isOn: p.dualSenseLightbar)
                    SettingToggleRow("PlayStation Touchpad Gestures", description: "Enables capacitive swipe & map gestures on DualSense / DualShock 4 touchpads.", badge: "LARP_DS_TOUCHPAD", isOn: p.dualSenseTouchpad)
                }
            }

            TavernCard(
                title: "Built-In Controller Screenshot Hotkey",
                subtitle: "Optional zero-overhead background helper that snaps screenshots with one controller button and exits automatically when the game closes.",
                trailing: AnyView(
                    StatusPill(
                        text: vm.envInfo.hasCleanShot ? "CleanShot X Detected" : "Native macOS Capture",
                        color: vm.envInfo.hasCleanShot ? TavernTheme.success : TavernTheme.textSecondary,
                        icon: "camera.fill"
                    )
                )
            ) {
                VStack(alignment: .leading, spacing: 12) {
                    SettingToggleRow(
                        "Enable One-Button Screenshot Hotkey",
                        description: "Runs an event-driven helper (0% CPU while playing) that triggers CleanShot X (if open) or macOS screencapture.",
                        isOn: $vm.config.screenshotHotkey.enabled
                    )

                    if vm.config.screenshotHotkey.enabled {
                        Divider().background(TavernTheme.border)

                        labeledRow("Your Controller") {
                            Picker("", selection: $vm.config.screenshotHotkey.controllerKind) {
                                ForEach(ControllerKind.allCases) { Text($0.label).tag($0) }
                            }
                            .labelsHidden()
                            .frame(width: 310)
                            .onChange(of: vm.config.screenshotHotkey.controllerKind) { _, newKind in
                                if !newKind.availableButtons.contains(where: { $0.id == vm.config.screenshotHotkey.buttonId }),
                                   let first = newKind.availableButtons.first {
                                    vm.config.screenshotHotkey.buttonId = first.id
                                }
                            }
                        }

                        labeledRow("Assigned Screenshot Button") {
                            HStack(spacing: 8) {
                                Picker("", selection: $vm.config.screenshotHotkey.buttonId) {
                                    ForEach(vm.config.screenshotHotkey.controllerKind.availableButtons) { opt in
                                        Text(opt.label).tag(opt.id)
                                    }
                                }
                                .labelsHidden()
                                .frame(width: 260)

                                Button(vm.isListeningForButton ? "Listening... Press Button" : "Detect Button") {
                                    if vm.isListeningForButton {
                                        vm.stopInteractiveButtonBind()
                                    } else {
                                        vm.beginInteractiveButtonBind()
                                    }
                                }
                                .buttonStyle(TavernSecondaryButtonStyle())
                            }
                        }

                        labeledRow("Screenshot Save Folder") {
                            HStack(spacing: 8) {
                                Text(vm.config.screenshotHotkey.saveDirectory)
                                    .font(.system(size: 11.5, design: .monospaced))
                                    .foregroundStyle(TavernTheme.textSecondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Button("Choose...") {
                                    let panel = NSOpenPanel()
                                    panel.canChooseFiles = false
                                    panel.canChooseDirectories = true
                                    panel.canCreateDirectories = true
                                    if panel.runModal() == .OK, let url = panel.url {
                                        vm.config.screenshotHotkey.saveDirectory = url.path
                                    }
                                }
                                .buttonStyle(TavernSecondaryButtonStyle())
                            }
                        }

                        Text("This folder is also bound to LARP_PHOTO_DIR so both in-game Photo Studio shots and controller screenshots save together. Tip: if binding PS/Xbox Home, disable 'Home button opens Games/Launchpad' in macOS System Settings → Game Controllers.")
                            .font(.system(size: 11))
                            .foregroundStyle(TavernTheme.textMuted)
                    }
                }
            }
        }
    }

    // MARK: - 3. Performance & Visual Bug Fixes

    private var performanceSection: some View {
        let p = vm.activeProfileBinding
        return Group {
            TavernCard(
                title: "Latency & Responsiveness",
                subtitle: "Cuts queued-frame lag — especially helpful with 2× / 3× Frame Generation.",
                trailing: vm.envInfo.capabilities.supportsAntiLag ? nil : AnyView(
                    StatusPill(text: "Not in Build (PR #63)", color: TavernTheme.warning, icon: "info.circle")
                )
            ) {
                VStack(spacing: 8) {
                    if !vm.envInfo.capabilities.supportsAntiLag {
                        Text("Your current vodka-macos checkout does not include PR #63 yet. Leaving these on is safe (ignored on stock main) and activates automatically once merged.")
                            .font(.system(size: 11.5))
                            .foregroundStyle(TavernTheme.warning)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    SettingToggleRow("Adaptive Pre-Input Anti-Lag", description: "Holds frame start just-in-time before input sampling to drop end-to-end latency without starving the GPU.", badge: "LARP_ANTI_LAG", isOn: p.antiLag)
                    SettingToggleRow("Fresh On-Demand Input Polling", description: "Wakes the controller polling thread immediately on frame read instead of waiting for the 8 ms poll tick.", badge: "LARP_INPUT_FRESH", isOn: p.freshInput)
                }
            }

            TavernCard(
                title: "Apple Silicon Shader & RT Optimizations",
                subtitle: "Proven opt-in optimizations — all cache-keyed safely (warm cache once after toggling).",
                trailing: vm.envInfo.capabilities.supportsOptInPerfPack ? nil : AnyView(
                    StatusPill(text: "Some Flags Need PR #65", color: TavernTheme.warning, icon: "info.circle")
                )
            ) {
                VStack(spacing: 8) {
                    SettingToggleRow("Core macOS Metal Optimizations", description: "Enables proven safe Apple Silicon wins (parallel direct heaps, TBDR discard, RT reuse/specialization, streaming, TLAS refit kept OFF to prevent flicker).", isOn: p.macosCoreOptimizations)
                    SettingToggleRow("Local Wave32 Shader Lowering (Known 27)", description: "Lowers 27 verified Wave64 compute shaders to native Apple Silicon Wave32.", badge: "HALVES_LOCAL", isOn: p.halvesLocalKnown)
                    SettingToggleRow("LDS Commutative Barrier Elision", description: "Removes redundant split-wave LDS barriers between consecutive commutative atomics.", badge: "LDS_WAITS", isOn: p.ldsWaits)
                    SettingToggleRow("Guarded Select Elimination", description: "Simplifies redundant guarded selects in translated DXIL bitcode.", badge: "GUARDED_SELECTS", isOn: p.guardedSelects)
                    SettingToggleRow("Wave32 Ray-Binning Pass", description: "Optimizes ray-binning histogram loops using Wave32 waveMatch intrinsics.", badge: "RAY_BIN_OPT", isOn: p.rayBinOpt)
                    SettingToggleRow("Apple AGX Fast VALU Lowering", description: "Bit-exact Apple GPU DAZ/FTZ float lowering and exponent-interval folding.", badge: "AGX_FAST_VALU", isOn: p.agxFastValu)
                    SettingToggleRow("Dead Exchange Barrier Elision", description: "Drops dead split-wave LDS exchange barriers via dedicated slot arrays.", badge: "DEAD_BARRIERS", isOn: p.deadBarriers)
                    SettingToggleRow("Bitcode Cleanup Passes", description: "Enables clamp hoisting, twin strips, and CFG edge joining.", badge: "TWIN/CLAMP/JOIN", isOn: p.bitcodePasses)
                    SettingToggleRow("Tempo RT Denoiser & Shadow Pack", description: "Enables Tempo RT stabilization rules and shadow-atlas sparse bitmask walking.", badge: "TEMPO_RT/PACK", isOn: p.tempoRT)
                        .onChange(of: p.tempoRT.wrappedValue) { _, val in p.tempoPack.wrappedValue = val }
                    SettingToggleRow("Tequila Shader Replace Pack", description: "Uses local target/shader-replace-tequila replacements when installed.", badge: "TEQUILA", isOn: p.tequilaShaders)
                }
            }

            TavernCard(title: "Visual Bug Fixes & Image Quality", subtitle: "Targeted fixes for Apple Silicon / Metal rendering quirks.") {
                VStack(spacing: 8) {
                    SettingToggleRow("Night Lamp Conservative Grid Fix", description: "Fixes flickering/dark streetlamp cells at night on Apple Silicon without Geometry Shader overhead.", badge: "CONSERVATIVE_GRID", isOn: p.conservativeGrid)
                    SettingToggleRow("Overhead Power Line & Thin Wire Fix", description: "Prevents overhead wires and thin railings from disappearing between pixel centers.", badge: "WIRE_FIX", isOn: p.wireFix)
                    SettingToggleRow("Full-Resolution Per-Pixel Sun Shadows", description: "Replaces checkerboard sun-shadow shimmer with the title's built-in full-res twin shaders.", badge: "FULL_SUN_SHADOWS", isOn: p.fullSunShadows)
                    SettingToggleRow("Weather & Rain Stabilization", description: "Fixes weather/rain rendering artifacts on Metal.", badge: "WEATHER_FIX", isOn: p.weatherFix)
                    SettingToggleRow("M5 Ultra Water Reflection Dropout Fix", description: "Enable if water reflections disappear under Ultra/Full Reflections on Apple M5.", badge: "WATER_REFLECT_FIX", isOn: p.waterReflectFix)
                    SettingToggleRow("Fidelity RT Water & Glass Fix", description: "Fixes sunlit horizon water squares and sparse glass reflections.", badge: "FIDELITY_RT", isOn: p.fidelityRT)
                    SettingToggleRow("Indirect Light NaN Guard", description: "Enforces strict float limits on temporal indirect-light accumulation shaders.", badge: "LIGHT_LIMITS", isOn: p.lightLimits)
                    SettingToggleRow("16-Bit Depth Bias Fix", description: "Fixes shadow acne on promoted 16-bit shadow depth targets.", badge: "DEPTH16_BIAS", isOn: p.depth16Bias)
                    SettingToggleRow("Sharper Distant Textures", description: "Raises mip streaming scale (1.5×) and disables fast-driving texture holdback.", badge: "SHARPER_TEXTURES", isOn: p.sharperTextures)
                    Divider().background(TavernTheme.border)
                    labeledRow("Anisotropic Filtering (\(p.anisotropy.wrappedValue)×)") {
                        Picker("", selection: p.anisotropy) {
                            Text("Off (1×)").tag(1)
                            Text("4×").tag(4)
                            Text("8×").tag(8)
                            Text("16× (Recommended)").tag(16)
                        }
                        .labelsHidden()
                        .frame(width: 200)
                    }
                    labeledRow("Sun Shadow Distance (\(String(format: "%.1f×", p.sunShadowDistance.wrappedValue)))") {
                        Slider(value: p.sunShadowDistance, in: 1.0...3.0, step: 0.5)
                            .tint(TavernTheme.accentYellow)
                            .frame(width: 200)
                    }
                    labeledRow("Sun Shadow Sharpness (\(String(format: "%.1f×", p.sunShadowSharpness.wrappedValue)))") {
                        Slider(value: p.sunShadowSharpness, in: 1.0...6.0, step: 0.5)
                            .tint(TavernTheme.accentYellow)
                            .frame(width: 200)
                    }
                }
            }
        }
    }

    // MARK: - 4. Advanced / Experimental (All Toggles & Currently Active Inspector)

    private var experimentalSection: some View {
        let effective = vm.effectiveEnvDictionary()
        let activePairs = effective
            .filter { $0.value != "0" && $0.value.lowercased() != "off" && $0.value.lowercased() != "false" }
            .sorted { $0.key < $1.key }

        let categories = ["All"] + Array(NSOrderedSet(array: ExperimentalFlagRegistry.all.map(\.category))) as! [String]
        let filteredFlags = ExperimentalFlagRegistry.all.filter { flag in
            let catOK = expCategoryFilter == "All" || flag.category == expCategoryFilter
            let q = expSearch.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let searchOK = q.isEmpty || flag.id.lowercased().contains(q) || flag.label.lowercased().contains(q) || flag.description.lowercased().contains(q)
            return catOK && searchOK
        }

        return Group {
            // Experimental caution banner
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(TavernTheme.warning)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Experimental & Advanced Flags")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(.white)
                    Text("These flags are intended for advanced testing and troubleshooting. Changing experimental or caution flags may reduce FPS, cause graphical glitches, or affect stability.")
                        .font(.system(size: 12))
                        .foregroundStyle(TavernTheme.textSecondary)
                }
                Spacer()
                if !vm.config.activeProfile.experimentalOverrides.isEmpty {
                    Button("Clear Overrides (\(vm.config.activeProfile.experimentalOverrides.count))") {
                        var p = vm.config.activeProfile
                        p.experimentalOverrides.removeAll()
                        vm.config.activeProfile = p
                        vm.showToast("Cleared all experimental overrides")
                    }
                    .buttonStyle(TavernSecondaryButtonStyle())
                }
            }
            .padding(14)
            .background(TavernTheme.accentYellowDim)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(TavernTheme.accentYellow.opacity(0.45), lineWidth: 1))

            // Currently Enabled Summary
            TavernCard(
                title: "Presently Enabled Flags (\(activePairs.count))",
                subtitle: "Live snapshot of every active environment variable that will be passed on launch for '\(vm.config.activeProfile.name)'."
            ) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(activePairs, id: \.key) { pair in
                            HStack(spacing: 4) {
                                Text(pair.key)
                                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(.white)
                                Text("=\(pair.value)")
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(TavernTheme.accentYellow)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(TavernTheme.bgInput)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(TavernTheme.borderStrong, lineWidth: 1))
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            // Full Experimental Flag Catalog
            TavernCard(
                title: "All Available Toggles & Overrides",
                subtitle: "Search or filter every supported flag. Overrides take precedence over standard switches above.",
                trailing: AnyView(
                    TextField("Search flag...", text: $expSearch)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 190)
                )
            ) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 6) {
                        ForEach(categories, id: \.self) { cat in
                            let on = expCategoryFilter == cat
                            Button(cat) { expCategoryFilter = cat }
                                .font(.system(size: 11.5, weight: on ? .bold : .medium))
                                .foregroundStyle(on ? .black : TavernTheme.textSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(on ? TavernTheme.accentYellow : Color.white.opacity(0.06))
                                )
                                .buttonStyle(.plain)
                        }
                    }

                    ForEach(filteredFlags) { flag in
                        experimentalFlagRow(flag, effective: effective)
                    }
                }
            }
        }
    }

    private func experimentalFlagRow(_ flag: ExperimentalFlagSpec, effective: [String: String]) -> some View {
        let currentVal = effective[flag.id] ?? ""
        let isOverridden = vm.config.activeProfile.experimentalOverrides[flag.id] != nil
        let isEffectivelyOn = !currentVal.isEmpty && currentVal != "0" && currentVal.lowercased() != "off"
        let riskColor: Color = {
            switch flag.risk {
            case .safe: return TavernTheme.success
            case .experimental: return TavernTheme.warning
            case .caution: return TavernTheme.danger
            }
        }()

        return HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(flag.label)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text(flag.id)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(TavernTheme.accentYellow)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(TavernTheme.accentYellowDim)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    Text(flag.risk.rawValue.uppercased())
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(riskColor)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(riskColor.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    if isOverridden {
                        Text("OVERRIDDEN")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(TavernTheme.accentPink)
                    }
                }
                Text(flag.description)
                    .font(.system(size: 11.5))
                    .foregroundStyle(TavernTheme.textSecondary)
            }

            Spacer()

            // Live status badge + control
            switch flag.kind {
            case .boolSwitch(let onValue, let offValue):
                Toggle("", isOn: Binding(
                    get: { isEffectivelyOn },
                    set: { vm.setExperimentalOverride(key: flag.id, value: $0 ? onValue : offValue) }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(TavernTheme.accentYellow)

            case .choices(let opts):
                Picker("", selection: Binding(
                    get: { opts.contains(currentVal) ? currentVal : (opts.first ?? "") },
                    set: { vm.setExperimentalOverride(key: flag.id, value: $0) }
                )) {
                    ForEach(opts, id: \.self) { opt in
                        Text(opt).tag(opt)
                    }
                }
                .labelsHidden()
                .frame(width: 110)

            case .text(let placeholder):
                TextField(placeholder, text: Binding(
                    get: { vm.config.activeProfile.experimentalOverrides[flag.id] ?? currentVal },
                    set: { vm.setExperimentalOverride(key: flag.id, value: $0) }
                ))
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 11.5, design: .monospaced))
                .frame(width: 120)
            }
        }
        .padding(10)
        .background(TavernTheme.bgInput)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(isEffectivelyOn ? TavernTheme.accentYellow.opacity(0.28) : TavernTheme.border, lineWidth: 1)
        )
    }

    // MARK: - 5. Launcher Behavior & Raw Command

    private var advancedSection: some View {
        let p = vm.activeProfileBinding
        let preview = LaunchService.previewShellCommand(config: vm.config, profile: vm.config.activeProfile)
        return Group {
            TavernCard(title: "Tavern Behavior & Appearance", subtitle: "Keep memory & CPU usage zero during gameplay, or personalize the hero banner.") {
                VStack(spacing: 12) {
                    SettingToggleRow(
                        "Auto-Close Tavern on Game Launch",
                        description: "Recommended: exits Tavern immediately after launching the game so zero resources are consumed while playing.",
                        isOn: $vm.config.autoCloseOnLaunch
                    )
                    SettingToggleRow(
                        "Prevent Mac Sleep While Playing",
                        description: "Prevents macOS from dimming or sleeping the display during long controller-only sessions.",
                        badge: "VODKA_KEEP_AWAKE",
                        isOn: p.keepAwake
                    )
                    SettingToggleRow(
                        "Force macOS Stereo Audio",
                        description: "Forces stereo mixdown on macOS audio endpoints — turn on if voices or surround channels sound quiet on headphones/DACs.",
                        badge: "LARP_MACOS_STEREO",
                        isOn: p.forceStereoAudio
                    )
                    Divider().background(TavernTheme.border)
                    labeledRow("Custom Hero Banner Image") {
                        HStack(spacing: 8) {
                            Text(vm.config.customHeroImagePath.isEmpty ? "Built-in Minimalist Twilight Art" : (vm.config.customHeroImagePath as NSString).lastPathComponent)
                                .font(.system(size: 12))
                                .foregroundStyle(TavernTheme.textSecondary)
                            Button("Choose Image...") {
                                let panel = NSOpenPanel()
                                panel.allowedContentTypes = [.png, .jpeg, .webP]
                                if panel.runModal() == .OK, let url = panel.url {
                                    vm.config.customHeroImagePath = url.path
                                }
                            }
                            .buttonStyle(TavernSecondaryButtonStyle())
                            if !vm.config.customHeroImagePath.isEmpty {
                                Button("Reset") { vm.config.customHeroImagePath = "" }
                                    .buttonStyle(TavernSecondaryButtonStyle())
                            }
                        }
                    }
                }
            }

            TavernCard(
                title: "Owned Add-On Entitlements (LARP_OWNED)",
                subtitle: "Enable add-on durables you own on your console account (forwarded cleanly via LARP_OWNED)."
            ) {
                VStack(spacing: 10) {
                    SettingToggleRow(
                        "Add-On Pack 1",
                        description: "Includes store entitlement 9PN4LLBR8RCH in LARP_OWNED.",
                        badge: "9PN4LLBR8RCH",
                        isOn: p.enableAddon1
                    )
                    SettingToggleRow(
                        "Add-On Pack 2",
                        description: "Includes store entitlement 9PLVSSH8849X in LARP_OWNED.",
                        badge: "9PLVSSH8849X",
                        isOn: p.enableAddon2
                    )
                    Divider().background(TavernTheme.border)
                    TextField("Additional store IDs (optional, comma-separated)", text: p.ownedEntitlements)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 12, design: .monospaced))
                }
            }

            TavernCard(title: "Custom Environment Overrides", subtitle: "Power users: add any extra KEY=VALUE lines below (one per line; overrides switches above).") {
                TextEditor(text: p.customEnvLines)
                    .font(.system(size: 12, design: .monospaced))
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .frame(height: 95)
                    .background(TavernTheme.bgInput)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(TavernTheme.border, lineWidth: 1))
            }

            TavernCard(
                title: "Live Launch Command Preview",
                subtitle: "Exact shell command Tavern will execute (or export into a .app shortcut).",
                trailing: AnyView(
                    Button("Copy Command") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(preview, forType: .string)
                        vm.showToast("Copied full launch command to clipboard")
                    }
                    .buttonStyle(TavernSecondaryButtonStyle())
                )
            ) {
                ScrollView(.horizontal) {
                    Text(preview)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Color(hex: 0xD4D4DC))
                        .textSelection(.enabled)
                        .padding(12)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(TavernTheme.bgInput)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(TavernTheme.border, lineWidth: 1))
            }
        }
    }

    private func labeledRow<Content: View>(_ label: String, @ViewBuilder trailing: () -> Content) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(TavernTheme.textPrimary)
            Spacer()
            trailing()
        }
    }
}
