import AppKit
import SwiftUI

struct SetupBuildView: View {
    @EnvironmentObject var vm: TavernViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                pathsCard
                githubSyncCard
                buildConsoleCard
            }
            .padding(.horizontal, 24)
            .padding(.top, 38)
            .padding(.bottom, 24)
        }
        .background(TavernTheme.bgRoot)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Setup, Build & GitHub Sync")
                    .font(.system(size: 22, weight: .bold))
                Text("Configure game paths, sync your checkout to mathiash98/vodka-macos main, and build the macOS host binary.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(TavernTheme.textSecondary)
            }
            Spacer()
            Button {
                vm.clearShaderCache()
            } label: {
                Label("Clear Shader Cache", systemImage: "trash")
            }
            .buttonStyle(TavernSecondaryButtonStyle())
            .disabled(!vm.envInfo.shaderCache.isWarm || vm.isPrewarming)

            Button {
                vm.refreshAll()
            } label: {
                Label("Rescan Mac", systemImage: "arrow.clockwise")
            }
            .buttonStyle(TavernSecondaryButtonStyle())
        }
    }

    private var pathsCard: some View {
        TavernCard(
            title: "1. Directories & Environment Check",
            subtitle: "Point Tavern to your vodka-macos folder and game files (or clone a fresh vodka-macos repo in one click)."
        ) {
            VStack(alignment: .leading, spacing: 14) {
                // Health & build capability chips
                HStack(spacing: 8) {
                    StatusPill(text: vm.isReadyToPlay ? "vodka-macos OK" : "Repo Missing", color: vm.isReadyToPlay ? TavernTheme.success : TavernTheme.warning)
                    StatusPill(text: EnvironmentScanner.isValidGameDir(vm.config.gameFilesPath) ? "Game Files OK" : "Pick Game Folder", color: EnvironmentScanner.isValidGameDir(vm.config.gameFilesPath) ? TavernTheme.success : TavernTheme.warning)
                    StatusPill(text: vm.envInfo.hasVodkaBinary ? "vodka.exe Built" : "Not Built Yet", color: vm.envInfo.hasVodkaBinary ? TavernTheme.success : TavernTheme.warning)
                    StatusPill(text: vm.envInfo.capabilities.supportsAntiLag ? "Anti-Lag ✓" : "Anti-Lag (PR #63)", color: vm.envInfo.capabilities.supportsAntiLag ? TavernTheme.success : TavernTheme.textSecondary)
                    StatusPill(text: vm.envInfo.capabilities.supportsRedstoneFG ? "Redstone FG ✓" : "Redstone (PR #64)", color: vm.envInfo.capabilities.supportsRedstoneFG ? TavernTheme.success : TavernTheme.textSecondary)
                    StatusPill(text: vm.envInfo.capabilities.supportsOptInPerfPack ? "Opt-In Pack ✓" : "Opt-In Pack (PR #65)", color: vm.envInfo.capabilities.supportsOptInPerfPack ? TavernTheme.success : TavernTheme.textSecondary)
                }

                pathPickerRow(
                    label: "vodka-macos Folder",
                    path: $vm.config.vodkaRepoPath,
                    placeholder: "Select folder containing start-macos.sh",
                    extraButtonTitle: "Clone Fresh"
                ) {
                    let panel = NSOpenPanel()
                    panel.canChooseFiles = false
                    panel.canChooseDirectories = true
                    panel.canCreateDirectories = true
                    panel.prompt = "Clone vodka-macos Into Folder"
                    if panel.runModal() == .OK, let dir = panel.url {
                        let target = dir.appendingPathComponent("vodka-macos").path
                        vm.cloneFreshRepo(into: target)
                    }
                }

                pathPickerRow(
                    label: "Game Files Folder",
                    path: $vm.config.gameFilesPath,
                    placeholder: "Select folder containing game_scarlett_master.exe & .rpf files"
                )

                pathPickerRow(
                    label: "Data & Saves Directory (LARP_DATA_DIR)",
                    path: $vm.config.dataDirPath,
                    placeholder: "Auto (~/.cache/vodka-macos/data-ps5-pro or data)"
                )

                pathPickerRow(
                    label: "FSR 4 Source Folder (Optional)",
                    path: vm.activeProfileBinding.fsr4SourcePath,
                    placeholder: "Auto (<repo>/fsr4-v4.8.3)"
                )

                pathPickerRow(
                    label: "Custom Wine / CrossOver App (Optional, --wine)",
                    path: $vm.config.customWinePath,
                    placeholder: "Auto (MetalSharp Wine — or select CrossOver.app)",
                    allowFiles: true
                )

                pathPickerRow(
                    label: "Custom GPTK / D3DMetal Directory (Optional, --gptk)",
                    path: $vm.config.customGPTKPath,
                    placeholder: "Auto (bundled D3DMetal redist/lib)"
                )
            }
        }
    }

    private func pathPickerRow(
        label: String,
        path: Binding<String>,
        placeholder: String,
        allowFiles: Bool = false,
        extraButtonTitle: String? = nil,
        extraAction: (() -> Void)? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(TavernTheme.textSecondary)
            HStack(spacing: 8) {
                TextField(placeholder, text: path)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12, design: .monospaced))
                Button("Browse...") {
                    let panel = NSOpenPanel()
                    panel.canChooseFiles = allowFiles
                    panel.canChooseDirectories = true
                    panel.canCreateDirectories = true
                    if panel.runModal() == .OK, let url = panel.url {
                        path.wrappedValue = url.path
                        vm.refreshAll()
                    }
                }
                .buttonStyle(TavernSecondaryButtonStyle())

                if let extraButtonTitle, let extraAction {
                    Button(extraButtonTitle, action: extraAction)
                        .buttonStyle(TavernSecondaryButtonStyle())
                        .disabled(vm.isBusy)
                }
            }
        }
    }

    private var githubSyncCard: some View {
        TavernCard(
            title: "2. Sync with vodka-macos GitHub & Build",
            subtitle: "Pull the latest commits from github.com/mathiash98/vodka-macos (main) and rebuild the macOS host binary.",
            trailing: AnyView(
                HStack(spacing: 8) {
                    if !vm.repoStatus.localCommit.isEmpty {
                        StatusPill(
                            text: "\(vm.repoStatus.branch) @ \(vm.repoStatus.localCommit)",
                            color: TavernTheme.textSecondary
                        )
                    }
                    if vm.repoStatus.behindCount > 0 {
                        StatusPill(text: "\(vm.repoStatus.behindCount) Behind Main", color: TavernTheme.accentYellow)
                    }
                }
            )
        ) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Button {
                        vm.checkUpstreamUpdates()
                    } label: {
                        Label("Check for Updates", systemImage: "arrow.triangle.2.circlepath")
                    }
                    .buttonStyle(TavernSecondaryButtonStyle())
                    .disabled(vm.isBusy || vm.config.vodkaRepoPath.isEmpty)

                    Button {
                        vm.syncRepoToMain(autoStash: vm.repoStatus.hasLocalChanges)
                    } label: {
                        Label(
                            vm.repoStatus.hasLocalChanges ? "Stash & Sync to Main" : "Sync to Main",
                            systemImage: "arrow.down.to.line"
                        )
                    }
                    .buttonStyle(TavernSecondaryButtonStyle())
                    .disabled(vm.isBusy || vm.config.vodkaRepoPath.isEmpty)

                    Spacer()

                    Button {
                        vm.runBuild(crossArch: true)
                    } label: {
                        Label("Setup / Build CrossArch", systemImage: "hammer.fill")
                    }
                    .buttonStyle(TavernPrimaryButtonStyle())
                    .disabled(vm.isBusy || vm.config.vodkaRepoPath.isEmpty)
                }

                if vm.repoStatus.hasLocalChanges {
                    Text("Local uncommitted modifications detected in this checkout. Clicking 'Stash & Sync to Main' safely stashes them before pulling.")
                        .font(.system(size: 11.5))
                        .foregroundStyle(TavernTheme.warning)
                }

                if !vm.repoStatus.recentUpstreamCommits.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Incoming upstream commits:")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(TavernTheme.accentYellow)
                        ForEach(vm.repoStatus.recentUpstreamCommits, id: \.self) { line in
                            Text("• \(line)")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(TavernTheme.textSecondary)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(TavernTheme.bgInput)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
        }
    }

    private var buildConsoleCard: some View {
        TavernCard(
            title: "Live Build & Sync Output",
            subtitle: "Real-time output from git sync and start-macos.sh setup/build steps.",
            trailing: AnyView(
                Button("Clear") { vm.buildConsoleOutput = "" }
                    .buttonStyle(TavernSecondaryButtonStyle())
            )
        ) {
            ScrollView {
                Text(vm.buildConsoleOutput.isEmpty ? "Ready. Click 'Check for Updates', 'Sync to Main', or 'Setup / Build CrossArch' above." : vm.buildConsoleOutput)
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundStyle(vm.buildConsoleOutput.isEmpty ? TavernTheme.textMuted : Color(hex: 0xD8D8E0))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            }
            .frame(height: 210)
            .background(TavernTheme.bgInput)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(TavernTheme.border, lineWidth: 1))
        }
    }
}
