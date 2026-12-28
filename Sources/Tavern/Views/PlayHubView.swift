import AppKit
import SwiftUI

struct PlayHubView: View {
    @EnvironmentObject var vm: TavernViewModel
    @State private var showSaveProfileSheet = false
    @State private var newProfileName = ""
    @State private var showExportShortcutSheet = false
    @State private var shortcutAppName = "Claude Theft Auto VI"
    @State private var shortcutCustomIconURL: URL? = nil
    @State private var showPrewarmSheet = false

    private var heroImage: NSImage? {
        if !vm.config.customHeroImagePath.isEmpty,
           let custom = NSImage(contentsOfFile: vm.config.customHeroImagePath) {
            return custom
        }
        if let jpg = Bundle.module.url(forResource: "HeroArt", withExtension: "jpg"),
           let img = NSImage(contentsOf: jpg) {
            return img
        }
        if let png = Bundle.module.url(forResource: "HeroArt", withExtension: "png"),
           let img = NSImage(contentsOf: png) {
            return img
        }
        return nil
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                // 1. Full-bleed edge-to-edge key art
                if let img = heroImage {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                } else {
                    TavernTheme.bgRoot
                }

                // 2. Subtle cinematic dark readability scrim on left & bottom edges (keeps artwork vibrant!)
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.62),
                        Color.black.opacity(0.24),
                        Color.black.opacity(0.05)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.32),
                        Color.clear,
                        Color.black.opacity(0.50),
                        Color.black.opacity(0.92)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                // 3. Foreground layout: Top nav strip -> Center-left Play block -> Bottom quick cards
                VStack(alignment: .leading, spacing: 0) {
                    topBar
                        .padding(.top, 34)
                        .padding(.horizontal, 30)

                    Spacer()

                    heroActionCluster
                        .padding(.horizontal, 34)
                        .padding(.bottom, 26)

                    bottomQuickDock
                        .padding(.horizontal, 30)
                        .padding(.bottom, 24)
                }
            }
        }
        .sheet(isPresented: $showSaveProfileSheet) {
            saveProfileSheet
        }
        .sheet(isPresented: $showExportShortcutSheet) {
            exportShortcutSheet
        }
        .sheet(isPresented: $showPrewarmSheet) {
            prewarmSheet
        }
    }

    private var topBar: some View {
        HStack(spacing: 26) {
            Spacer()
            topNavLink("GAMES", active: true) { vm.selectedTab = .play }
            topNavLink("OPTIMIZER", active: false) { vm.selectedTab = .optimizer }
            topNavLink("MODS", active: false) { vm.selectedTab = .mods; vm.refreshMods() }
            topNavLink("SAVES", active: false) { vm.selectedTab = .saves; vm.refreshSaves() }
            topNavLink("SETTINGS", active: false) { vm.selectedTab = .settings }
        }
    }

    private func controllerStatusPill(_ ctrl: ConnectedControllerInfo) -> some View {
        let batColor: Color = {
            if ctrl.isCharging { return TavernTheme.success }
            guard let pct = ctrl.batteryPercent else { return Color.white.opacity(0.88) }
            if pct <= 20 { return TavernTheme.danger }
            if pct <= 40 { return TavernTheme.warning }
            return TavernTheme.success
        }()

        return HStack(spacing: 6) {
            Image(systemName: ctrl.controllerSymbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
            Text(ctrl.shortName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
            if let pct = ctrl.batteryPercent {
                Text("•")
                    .font(.system(size: 10))
                    .foregroundStyle(Color.white.opacity(0.45))
                Image(systemName: ctrl.batterySymbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(batColor)
                Text("\(pct)%")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(batColor)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Color.black.opacity(0.58))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.24), lineWidth: 1))
        .help("\(ctrl.name)\(ctrl.batteryPercent.map { " — Battery \($0)%\(ctrl.isCharging ? " (Charging)" : "")" } ?? "")")
    }

    private var keyboardStatusPill: some View {
        HStack(spacing: 6) {
            Image(systemName: "keyboard.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
            Text("Keyboard & Mouse")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.9))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Color.black.opacity(0.58))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.24), lineWidth: 1))
        .help("No controller connected — using Keyboard & Mouse")
    }

    private func topNavLink(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 12.5, weight: active ? .bold : .semibold))
                    .tracking(1.4)
                    .foregroundStyle(active ? .white : Color.white.opacity(0.68))
                Rectangle()
                    .fill(active ? TavernTheme.accentYellow : Color.clear)
                    .frame(height: 2)
            }
            .fixedSize()
        }
        .buttonStyle(.plain)
    }

    private var heroActionCluster: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Subtle crisp brand lockup: "TAVERN" + "for Vodka macOS"
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("FOR VODKA MACOS")
                        .font(.system(size: 11, weight: .black))
                        .tracking(2.0)
                        .foregroundStyle(TavernTheme.accentYellow)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.black.opacity(0.65))
                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))

                    StatusPill(
                        text: vm.envInfo.shaderCache.isWarm ? "Shaders Warm" : "Shaders Cold",
                        color: vm.envInfo.shaderCache.isWarm ? TavernTheme.success : TavernTheme.warning
                    )

                    if let ctrl = vm.connectedControllers.first {
                        controllerStatusPill(ctrl)
                    } else {
                        keyboardStatusPill
                    }
                }

                Text("CLAUDE THEFT AUTO VI")
                    .font(.system(size: 38, weight: .black))
                    .tracking(1.2)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.75), radius: 14, y: 4)

                Text("\(vm.config.activeProfile.consolePreset.shortLabel)  •  \(vm.config.activeProfile.resolution == .custom ? vm.config.activeProfile.customResolution : vm.config.activeProfile.resolution.rawValue.uppercased())  •  \(vm.config.activeProfile.frameGen.label.components(separatedBy: " (").first ?? "FG")  •  \(vm.config.activeProfile.fpsCap <= 0 ? "Uncapped" : "\(vm.config.activeProfile.fpsCap) FPS")")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.86))
                    .shadow(color: .black.opacity(0.8), radius: 8, y: 2)
            }

            if !vm.isReadyToPlay || !EnvironmentScanner.isValidGameDir(vm.config.gameFilesPath) {
                HStack(spacing: 12) {
                    Image(systemName: "folder.badge.questionmark")
                        .font(.system(size: 16))
                        .foregroundStyle(TavernTheme.accentYellow)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("First-Time Setup Required")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                        Text("Point Tavern to your game files folder and vodka-macos checkout before playing.")
                            .font(.system(size: 11.5))
                            .foregroundStyle(Color.white.opacity(0.8))
                    }
                    Spacer()
                    Button("Open Setup →") { vm.selectedTab = .setup }
                        .buttonStyle(TavernPrimaryButtonStyle())
                }
                .padding(12)
                .frame(maxWidth: 560)
                .background(Color.black.opacity(0.82))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(TavernTheme.accentYellow.opacity(0.5), lineWidth: 1))
            }

            // Primary PLAY button + Profile selector + Prewarm + Create .app
            HStack(spacing: 10) {
                Button {
                    vm.launchGame()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: vm.isGameRunning ? "gamecontroller.fill" : "play.fill")
                            .font(.system(size: 15, weight: .black))
                        Text(vm.isGameRunning ? "RUNNING" : "PLAY")
                    }
                    .frame(minWidth: 200)
                }
                .buttonStyle(TavernPrimaryButtonStyle(large: true))
                .disabled(!vm.isReadyToPlay || vm.isPrewarming)

                Menu {
                    ForEach(vm.config.profiles) { profile in
                        Button {
                            vm.config.activeProfileId = profile.id
                        } label: {
                            HStack {
                                Text(profile.name)
                                if profile.id == vm.config.activeProfileId {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                    Divider()
                    Button("Save Current Settings as Profile...") {
                        newProfileName = ""
                        showSaveProfileSheet = true
                    }
                    if vm.config.profiles.count > 1 {
                        Button("Delete Current Profile", role: .destructive) {
                            vm.deleteActiveProfile()
                        }
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "square.stack.3d.up.fill")
                            .foregroundStyle(TavernTheme.accentYellow)
                        Text(vm.config.activeProfile.name)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.7))
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 13)
                    .background(Color.black.opacity(0.72))
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(Color.white.opacity(0.22), lineWidth: 1))
                }
                .menuStyle(.borderlessButton)

                // Prewarm Shaders button right beside Create .app
                Button {
                    showPrewarmSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(vm.envInfo.shaderCache.isWarm ? TavernTheme.success : TavernTheme.accentYellow)
                            .frame(width: 7, height: 7)
                        Text(vm.envInfo.shaderCache.isWarm ? "Prewarm Shaders" : "Prewarm Shaders (Cold)")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 13)
                    .background(Color.black.opacity(0.72))
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .stroke(vm.envInfo.shaderCache.isWarm ? Color.white.opacity(0.22) : TavernTheme.accentYellow.opacity(0.7), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .disabled(!vm.isReadyToPlay)
                .help("Translate & preload shaders before playing (auto-closes when done)")

                Button {
                    shortcutAppName = "Claude Theft Auto VI (\(vm.config.activeProfile.name))"
                    shortcutCustomIconURL = nil
                    showExportShortcutSheet = true
                } label: {
                    Label("Create .app", systemImage: "app.badge.plus")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 13)
                        .background(Color.black.opacity(0.72))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(Color.white.opacity(0.22), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .help("Export a standalone double-clickable .app shortcut for this profile")
            }

            if vm.config.autoCloseOnLaunch {
                Text("Auto-closes Tavern on launch to keep 100% of Mac resources free for gameplay.")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.72))
                    .shadow(color: .black.opacity(0.9), radius: 6)
            }
        }
    }

    // Dark frosted horizontal quick-card strip along the bottom edge
    private var bottomQuickDock: some View {
        let p = vm.activeProfileBinding
        return HStack(spacing: 12) {
            // Card 1: Quick Pre-Launch Tweaks
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("QUICK SETTINGS")
                        .font(.system(size: 10.5, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(TavernTheme.accentYellow)
                    Spacer()
                    Button("All →") { vm.selectedTab = .settings }
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.75))
                        .buttonStyle(.plain)
                }
                HStack(spacing: 8) {
                    compactPicker("Preset", selection: p.consolePreset) {
                        ForEach(ConsolePreset.allCases) { Text($0.shortLabel).tag($0) }
                    }
                    compactPicker("Frame Gen", selection: p.frameGen) {
                        ForEach(FrameGenMode.allCases) { Text($0.label.components(separatedBy: " (").first ?? $0.label).tag($0) }
                    }
                    compactPicker("Glyphs", selection: p.glyphStyle) {
                        ForEach(GlyphStyle.allCases) { Text($0.label.components(separatedBy: " (").first ?? $0.label).tag($0) }
                    }
                    compactPicker("Input", selection: p.inputMode) {
                        ForEach(InputSourceMode.allCases) { Text($0.label.components(separatedBy: " (").first ?? $0.label).tag($0) }
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.black.opacity(0.78))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))

            // Card 2: VISE Mods
            quickTile(
                tag: "VISE MODS",
                headline: vm.viseInfo.isInstalled ? "\(vm.viseInfo.items.filter(\.isEnabled).count) Active" : "Not Installed",
                detail: vm.viseInfo.isInstalled ? "Plugins & Luau scripts" : "1-Click Install Latest",
                actionTitle: "Manage"
            ) {
                vm.selectedTab = .mods
                vm.refreshMods()
            }

            // Card 3: Save Backups
            quickTile(
                tag: "SAVE FILES",
                headline: "\(vm.saveBackups.count) Backup\(vm.saveBackups.count == 1 ? "" : "s")",
                detail: "Snapshot or restore",
                actionTitle: "Backup Now"
            ) {
                vm.backupSavesNow()
            }

            // Card 4: GitHub Sync & Build
            quickTile(
                tag: "VODKA SYNC",
                headline: vm.envInfo.hasVodkaBinary ? "Host Ready" : "Needs Build",
                detail: vm.repoStatus.behindCount > 0 ? "\(vm.repoStatus.behindCount) updates on main" : "Sync & build main",
                actionTitle: "Open"
            ) {
                vm.selectedTab = .setup
            }
        }
    }

    private func compactPicker<T: Hashable, Content: View>(
        _ label: String,
        selection: Binding<T>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(TavernTheme.textMuted)
            Picker("", selection: selection) {
                content()
            }
            .labelsHidden()
            .controlSize(.small)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func quickTile(
        tag: String,
        headline: String,
        detail: String,
        actionTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(tag)
                .font(.system(size: 10, weight: .bold))
                .tracking(1.0)
                .foregroundStyle(TavernTheme.accentYellow)
            Text(headline)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
            Text(detail)
                .font(.system(size: 11))
                .foregroundStyle(TavernTheme.textSecondary)
                .lineLimit(1)
            Spacer(minLength: 2)
            Button(actionTitle, action: action)
                .buttonStyle(TavernSecondaryButtonStyle())
                .controlSize(.small)
        }
        .padding(14)
        .frame(width: 152, height: 108, alignment: .leading)
        .background(Color.black.opacity(0.78))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 1))
    }

    private var saveProfileSheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Save Launch Profile")
                .font(.system(size: 17, weight: .bold))
            Text("Saves all current graphics, frame gen, control, and opt-in command flags as a reusable profile.")
                .font(.system(size: 12.5))
                .foregroundStyle(TavernTheme.textSecondary)
            TextField("Profile name (e.g. M5 Pro Ultra)", text: $newProfileName)
                .textFieldStyle(.roundedBorder)
            HStack {
                Spacer()
                Button("Cancel") { showSaveProfileSheet = false }
                    .buttonStyle(TavernSecondaryButtonStyle())
                Button("Save Profile") {
                    vm.saveAsNewProfile(name: newProfileName)
                    showSaveProfileSheet = false
                }
                .buttonStyle(TavernPrimaryButtonStyle())
                .disabled(newProfileName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(22)
        .frame(width: 400)
        .background(TavernTheme.bgCard)
    }

    private var exportShortcutSheet: some View {
        let previewIcon: NSImage? = {
            if let u = shortcutCustomIconURL, let custom = NSImage(contentsOf: u) {
                return custom
            }
            if let def = Bundle.module.url(forResource: "AppIcon", withExtension: "png") {
                return NSImage(contentsOf: def)
            }
            return nil
        }()

        return VStack(alignment: .leading, spacing: 16) {
            Text("Create Quick-Launch .app Shortcut")
                .font(.system(size: 17, weight: .bold))
            Text("Generates a standalone double-clickable macOS .app shortcut using your active profile ('\(vm.config.activeProfile.name)') and screenshot hotkey settings.")
                .font(.system(size: 12.5))
                .foregroundStyle(TavernTheme.textSecondary)

            TextField("App Shortcut Name", text: $shortcutAppName)
                .textFieldStyle(.roundedBorder)

            // Custom App Icon Picker
            HStack(spacing: 14) {
                if let icon = previewIcon {
                    Image(nsImage: icon)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 58, height: 58)
                        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(TavernTheme.borderStrong, lineWidth: 1))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("App Icon")
                        .font(.system(size: 13, weight: .semibold))
                    Text(shortcutCustomIconURL?.lastPathComponent ?? "Default Tavern Icon (PNG, JPG, WebP, or .icns)")
                        .font(.system(size: 11.5))
                        .foregroundStyle(TavernTheme.textSecondary)
                        .lineLimit(1)
                    HStack(spacing: 8) {
                        Button("Choose Icon Image...") {
                            let panel = NSOpenPanel()
                            panel.canChooseFiles = true
                            panel.canChooseDirectories = false
                            panel.allowedContentTypes = [.png, .jpeg, .webP, .icns, .heic]
                            if panel.runModal() == .OK, let url = panel.url {
                                shortcutCustomIconURL = url
                            }
                        }
                        .buttonStyle(TavernSecondaryButtonStyle())

                        if shortcutCustomIconURL != nil {
                            Button("Use Default") {
                                shortcutCustomIconURL = nil
                            }
                            .buttonStyle(TavernSecondaryButtonStyle())
                        }
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TavernTheme.bgInput)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            HStack {
                Spacer()
                Button("Cancel") { showExportShortcutSheet = false }
                    .buttonStyle(TavernSecondaryButtonStyle())
                Button("Choose Folder & Export") {
                    let panel = NSOpenPanel()
                    panel.canChooseFiles = false
                    panel.canChooseDirectories = true
                    panel.canCreateDirectories = true
                    panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
                    panel.prompt = "Export .app Here"
                    if panel.runModal() == .OK, let dir = panel.url {
                        vm.exportQuickLaunchShortcut(
                            appName: shortcutAppName,
                            destination: dir,
                            customIconURL: shortcutCustomIconURL
                        )
                        showExportShortcutSheet = false
                    }
                }
                .buttonStyle(TavernPrimaryButtonStyle())
            }
        }
        .padding(22)
        .frame(width: 470)
        .background(TavernTheme.bgCard)
    }

    private var prewarmSheet: some View {
        let cache = vm.envInfo.shaderCache
        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Prewarm Shaders & Pipelines")
                        .font(.system(size: 18, weight: .bold))
                    Text(cache.summaryText)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(cache.isWarm ? TavernTheme.success : TavernTheme.accentYellow)
                }
                Spacer()
                StatusPill(
                    text: cache.isWarm ? "WARM" : "COLD",
                    color: cache.isWarm ? TavernTheme.success : TavernTheme.warning
                )
            }

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(TavernTheme.accentYellow)
                    .padding(.top, 2)
                Text("Prewarming compiles shaders and Metal pipelines for your active profile ('\(vm.config.activeProfile.name)') ahead of time to eliminate in-game shader stutter. **The game will open briefly and automatically close once prewarming finishes** — after it closes, simply click **PLAY** to launch normally.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(TavernTheme.textSecondary)
            }
            .padding(12)
            .background(TavernTheme.bgInput)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            if vm.isPrewarming || !vm.prewarmOutput.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        if vm.isPrewarming {
                            ProgressView().controlSize(.small).tint(TavernTheme.accentYellow)
                        } else if vm.prewarmCompleted {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(TavernTheme.success)
                        }
                        Text(vm.prewarmStage)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(.white)
                    }

                    ScrollView {
                        Text(vm.prewarmOutput.isEmpty ? "Preparing..." : vm.prewarmOutput)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(Color(hex: 0xD4D4DC))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                    }
                    .frame(height: 170)
                    .background(TavernTheme.bgInput)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(TavernTheme.border, lineWidth: 1))
                }
            }

            HStack {
                if vm.isPrewarming {
                    Button("Stop Prewarm") {
                        vm.cancelShaderPrewarm()
                    }
                    .buttonStyle(TavernPrimaryButtonStyle(isDestructive: true))
                } else if cache.isWarm {
                    Button("Clear Cache") {
                        vm.clearShaderCache()
                    }
                    .buttonStyle(TavernSecondaryButtonStyle())
                }
                Spacer()
                Button("Close") {
                    showPrewarmSheet = false
                }
                .buttonStyle(TavernSecondaryButtonStyle())
                .disabled(vm.isPrewarming)

                if vm.prewarmCompleted {
                    Button("Launch Game Now") {
                        showPrewarmSheet = false
                        vm.launchGame()
                    }
                    .buttonStyle(TavernPrimaryButtonStyle())
                } else {
                    Button(cache.isWarm ? "Re-Warm Shaders" : "Start Prewarm") {
                        vm.startShaderPrewarm()
                    }
                    .buttonStyle(TavernPrimaryButtonStyle())
                    .disabled(vm.isPrewarming || !vm.isReadyToPlay)
                }
            }
        }
        .padding(22)
        .frame(width: 560)
        .background(TavernTheme.bgCard)
    }
}
