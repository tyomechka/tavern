import SwiftUI

struct HardwareOptimizerView: View {
    @EnvironmentObject var vm: TavernViewModel
    @State private var useCustomSimulator = false
    @State private var simGen: Int = 4
    @State private var simTier: MacHardwareSpecs.ChipTier = .pro
    @State private var simRAM: Int = 24

    private var activeSpecs: MacHardwareSpecs {
        if useCustomSimulator {
            return HardwareAdvisorService.makeCustomSpecs(generation: simGen, tier: simTier, ramGB: simRAM)
        }
        return vm.hardwareSpecs
    }

    private var recommendation: HardwareRecommendation {
        HardwareAdvisorService.recommend(for: activeSpecs)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                detectedHardwareCard
                simulatorBar
                recommendationCard
                tierReferenceTable
            }
            .padding(.horizontal, 24)
            .padding(.top, 38)
            .padding(.bottom, 28)
        }
        .background(TavernTheme.bgRoot)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Mac Hardware Optimizer")
                    .font(.system(size: 22, weight: .bold))
                Text("Covers every Apple Silicon chip (M1–M5, Base/Pro/Max/Ultra) & Unified Memory size, tuned for real RT and neural hardware.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(TavernTheme.textSecondary)
            }
            Spacer()
            Button {
                vm.hardwareSpecs = HardwareAdvisorService.detectCurrentMac()
                useCustomSimulator = false
                vm.showToast("Detected \(vm.hardwareSpecs.chipName) • \(vm.hardwareSpecs.ramGB) GB RAM")
            } label: {
                Label("Use My Detected Mac", systemImage: "cpu")
            }
            .buttonStyle(TavernSecondaryButtonStyle())
        }
    }

    private var detectedHardwareCard: some View {
        let s = vm.hardwareSpecs
        return TavernCard(
            title: "This Mac (Auto-Detected)",
            subtitle: s.macOSVersion,
            trailing: AnyView(
                StatusPill(
                    text: s.rtCapabilityLabel,
                    color: s.supportsMetal4Neural ? TavernTheme.success : TavernTheme.accentYellow,
                    icon: s.supportsMetal4Neural ? "sparkles" : "cpu.fill"
                )
            )
        ) {
            HStack(spacing: 14) {
                specBox(label: "CHIP", value: s.chipName, icon: "cpu.fill")
                specBox(label: "UNIFIED MEMORY", value: "\(s.ramGB) GB", icon: "memorychip.fill")
                specBox(label: "GPU", value: s.gpuName, icon: "display")
                specBox(label: "DEFAULT FG", value: s.generation >= 5 ? "Redstone 3×" : "MetalFX 2×", icon: "bolt.fill")
            }
        }
    }

    private func specBox(label: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(TavernTheme.accentYellow)
                Text(label)
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(TavernTheme.textMuted)
            }
            Text(value)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TavernTheme.bgInput)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(TavernTheme.border, lineWidth: 1))
    }

    private var simulatorBar: some View {
        TavernCard(
            title: "Explore Any Apple Silicon Mac (M1–M5 × RAM)",
            subtitle: "Toggle between your detected Mac or preview the tailored preset for any Apple Silicon configuration.",
            trailing: AnyView(
                Toggle("Custom Chip Preview", isOn: $useCustomSimulator)
                    .toggleStyle(.switch)
                    .tint(TavernTheme.accentYellow)
            )
        ) {
            if useCustomSimulator {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("GENERATION").font(.system(size: 10, weight: .bold)).foregroundStyle(TavernTheme.textMuted)
                        Picker("", selection: $simGen) {
                            ForEach(HardwareAdvisorService.supportedGenerations, id: \.self) { g in
                                Text("Apple M\(g)").tag(g)
                            }
                        }
                        .labelsHidden()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TIER").font(.system(size: 10, weight: .bold)).foregroundStyle(TavernTheme.textMuted)
                        Picker("", selection: $simTier) {
                            ForEach(MacHardwareSpecs.ChipTier.allCases) { t in
                                Text(t.rawValue).tag(t)
                            }
                        }
                        .labelsHidden()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("UNIFIED MEMORY").font(.system(size: 10, weight: .bold)).foregroundStyle(TavernTheme.textMuted)
                        Picker("", selection: $simRAM) {
                            ForEach(HardwareAdvisorService.supportedRAMOptions, id: \.self) { gb in
                                Text("\(gb) GB").tag(gb)
                            }
                        }
                        .labelsHidden()
                    }
                    Spacer()
                    StatusPill(text: activeSpecs.rtCapabilityLabel, color: activeSpecs.generation >= 5 ? TavernTheme.success : TavernTheme.accentYellow)
                }
            } else {
                Text("Showing optimal recommendations specifically calculated for your detected **\(vm.hardwareSpecs.chipName) (\(vm.hardwareSpecs.ramGB) GB)**.")
                    .font(.system(size: 12))
                    .foregroundStyle(TavernTheme.textSecondary)
            }
        }
    }

    private var recommendationCard: some View {
        let rec = recommendation
        let p = rec.recommendedProfile

        return TavernCard(
            title: rec.tierTitle,
            subtitle: rec.summary,
            trailing: AnyView(
                StatusPill(text: rec.badgeText, color: TavernTheme.accentYellow, icon: "wand.and.stars")
            )
        ) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    recPill("Preset", p.consolePreset.shortLabel)
                    recPill("Resolution", "\(Int(round(p.renderScale * 100)))% → \(p.resolution.rawValue.uppercased())")
                    recPill("Base Cap", p.fpsCap <= 0 ? "Uncapped" : "\(p.fpsCap) FPS")
                    recPill("Frame Gen", p.frameGen.label.components(separatedBy: " (").first ?? p.frameGen.rawValue)
                    recPill("Upscaler", p.upscaler == .off ? "Off" : p.upscaler.rawValue.uppercased())
                    recPill("Sun Shadows", p.fullSunShadows ? "Full-Res" : "Standard")
                    recPill("HDR", p.hdrEnabled ? "On" : "Off")
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("HARDWARE RATIONALE (\(rec.rtSummary.uppercased()))")
                        .font(.system(size: 10.5, weight: .bold))
                        .tracking(0.9)
                        .foregroundStyle(TavernTheme.accentYellow)
                    ForEach(rec.rationale, id: \.self) { line in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(TavernTheme.success)
                                .padding(.top, 2)
                            Text(line)
                                .font(.system(size: 12.5))
                                .foregroundStyle(TavernTheme.textPrimary)
                        }
                    }
                }

                if !rec.caveats.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        ForEach(rec.caveats, id: \.self) { note in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "info.circle.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(TavernTheme.warning)
                                    .padding(.top, 2)
                                Text(note)
                                    .font(.system(size: 12))
                                    .foregroundStyle(TavernTheme.textSecondary)
                            }
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(TavernTheme.bgInput)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                HStack(spacing: 10) {
                    Button {
                        vm.applyRecommendedProfile(p, saveAsNew: false)
                    } label: {
                        Label("Apply to Active Profile ('\(vm.config.activeProfile.name)')", systemImage: "checkmark.seal.fill")
                    }
                    .buttonStyle(TavernPrimaryButtonStyle())

                    Button {
                        vm.applyRecommendedProfile(p, saveAsNew: true)
                    } label: {
                        Label("Save as New Profile", systemImage: "plus.square.on.square")
                    }
                    .buttonStyle(TavernSecondaryButtonStyle())
                }
            }
        }
    }

    private func recPill(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title.uppercased())
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(TavernTheme.textMuted)
            Text(value)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TavernTheme.bgInput)
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
    }

    private var tierReferenceTable: some View {
        TavernCard(
            title: "Complete Apple Silicon Reference Matrix (M1–M5)",
            subtitle: "Redstone 3× (+ Hair Guard) is standard on all M5 chips; M1–M4 default to MetalFX 2× tuned for each generation's RT hardware."
        ) {
            VStack(spacing: 5) {
                matrixRow("Chip & RAM", "RT Hardware", "Preset", "Res / Scale", "Default FG", header: true)
                Divider().background(TavernTheme.border)
                matrixRow("M1 / M2 Base (16–24 GB)", "No HW RT (SW)", "Series S", "540p → 720p", "MetalFX 2×")
                matrixRow("M1 / M2 Pro (16–32 GB)", "No HW RT (SW)", "Series S", "600p → 1080p", "MetalFX 2×")
                matrixRow("M1 / M2 Max (32–64 GB)", "No HW RT (SW)", "Series S / X", "720p → 1080p", "MetalFX 2×")
                matrixRow("M1 / M2 Ultra (64+ GB)", "No HW RT (SW)", "Series X", "720p → 1080p", "MetalFX 2×")
                Divider().background(TavernTheme.border)
                matrixRow("M3 Base / M3 Pro (16–18 GB)", "1st-Gen RT (Light)", "Series S", "600p → 1080p", "MetalFX 2×")
                matrixRow("M3 Pro (36 GB) / M3 Max", "1st-Gen RT (Light)", "Series X", "720p → 1080p", "MetalFX 2×")
                matrixRow("M3 Ultra (96+ GB)", "1st-Gen RT (Light)", "Series X", "960p → 1440p", "MetalFX 2×")
                Divider().background(TavernTheme.border)
                matrixRow("M4 Base (16 GB / 24+ GB)", "2nd-Gen RT", "Series S / X", "720p → 1080p", "MetalFX 2×")
                matrixRow("M4 Pro (24–48 GB)", "2nd-Gen RT", "Series X", "720p → 1080p", "MetalFX 2×")
                matrixRow("M4 Max / Ultra (36–128 GB)", "2nd-Gen RT", "Series X / PS5 Pro", "960p → 1440p", "MetalFX 2×")
                Divider().background(TavernTheme.border)
                matrixRow("M5 Base (16 GB / 24+ GB)", "3rd-Gen RT + Neural", "Series S / X", "720p → 1080p", "Redstone 3× + Guard")
                matrixRow("M5 Pro (24 GB)", "3rd-Gen RT + Neural", "Series X", "720p → 1080p", "Redstone 3× + Guard")
                matrixRow("M5 Pro (36–48 GB)", "3rd-Gen RT + Neural", "PS5 Pro", "720p → 1080p", "Redstone 3× + Guard")
                matrixRow("M5 Max / Ultra (36–128+ GB)", "3rd-Gen RT + Neural", "PS5 Pro", "960p–1080p → 1440p", "Redstone 3× + Guard")
            }
        }
    }

    private func matrixRow(_ c1: String, _ c2: String, _ c3: String, _ c4: String, _ c5: String, header: Bool = false) -> some View {
        HStack(spacing: 8) {
            Text(c1).frame(maxWidth: .infinity, alignment: .leading)
            Text(c2).frame(width: 125, alignment: .leading)
            Text(c3).frame(width: 105, alignment: .leading)
            Text(c4).frame(width: 125, alignment: .leading)
            Text(c5).frame(width: 135, alignment: .leading)
        }
        .font(.system(size: header ? 10.5 : 11.2, weight: header ? .bold : .medium))
        .foregroundStyle(header ? TavernTheme.accentYellow : TavernTheme.textSecondary)
        .padding(.vertical, 2.5)
    }
}
