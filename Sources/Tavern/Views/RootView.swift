import AppKit
import SwiftUI

struct RootView: View {
    @EnvironmentObject var vm: TavernViewModel

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            HStack(spacing: 0) {
                sidebar
                mainContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(TavernTheme.bgRoot)
            .ignoresSafeArea(.all, edges: .top)

            if let toast = vm.toastMessage {
                HStack(spacing: 8) {
                    Image(systemName: vm.toastIsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .foregroundStyle(vm.toastIsError ? TavernTheme.danger : TavernTheme.accentYellow)
                    Text(toast)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(TavernTheme.textPrimary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.black.opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(vm.toastIsError ? TavernTheme.danger.opacity(0.6) : TavernTheme.accentYellow.opacity(0.55), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.55), radius: 14, y: 6)
                .padding(20)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.2), value: vm.toastMessage)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Iconic top-left square badge (Signature Pink + Black Beer Cup)
            HStack(spacing: 12) {
                if let url = Bundle.module.url(forResource: "AppIcon", withExtension: "png"),
                   let img = NSImage(contentsOf: url) {
                    Image(nsImage: img)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 42, height: 42)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("TAVERN")
                        .font(.system(size: 16, weight: .black))
                        .tracking(2.0)
                        .foregroundStyle(.white)
                    Text("for Vodka macOS")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(TavernTheme.accentYellow)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 38)
            .padding(.bottom, 26)

            // Library section header
            Text("MY LIBRARY")
                .font(.system(size: 10.5, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(TavernTheme.textMuted)
                .padding(.horizontal, 20)
                .padding(.bottom, 10)

            // Featured game entry (selects Play Hub)
            sidebarRow(
                tab: .play,
                title: "Claude Theft Auto VI",
                icon: "play.fill",
                isGameEntry: true
            )

            Text("LAUNCHER")
                .font(.system(size: 10.5, weight: .bold))
                .tracking(1.1)
                .foregroundStyle(TavernTheme.textMuted)
                .padding(.horizontal, 20)
                .padding(.top, 22)
                .padding(.bottom, 10)

            VStack(spacing: 2) {
                sidebarRow(tab: .optimizer, title: "Mac Optimizer", icon: "cpu.fill")
                sidebarRow(tab: .settings, title: "Settings", icon: "slider.horizontal.3")
                sidebarRow(tab: .mods, title: "Mods (VISE)", icon: "puzzlepiece.extension.fill")
                sidebarRow(tab: .saves, title: "Save Backups", icon: "externaldrive.fill")
                sidebarRow(tab: .setup, title: "Setup & Sync", icon: "arrow.triangle.2.circlepath")
                sidebarRow(tab: .logs, title: "Logs", icon: "doc.text.magnifyingglass")
            }

            Spacer()

            // Minimal status footer on pure black rail
            VStack(alignment: .leading, spacing: 8) {
                if vm.isBusy {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                            .tint(TavernTheme.accentYellow)
                        Text(vm.busyLabel.isEmpty ? "Working..." : vm.busyLabel)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(TavernTheme.accentYellow)
                            .lineLimit(1)
                    }
                }

                Divider().background(Color.white.opacity(0.1))

                HStack(spacing: 7) {
                    Circle()
                        .fill(vm.isReadyToPlay ? TavernTheme.success : TavernTheme.accentYellow)
                        .frame(width: 7, height: 7)
                    Text(vm.isReadyToPlay ? "Vodka Ready" : "Setup Needed")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(TavernTheme.textSecondary)
                    Spacer()
                    Button {
                        vm.refreshAll()
                        vm.showToast("Refreshed environment & status")
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(TavernTheme.textMuted)
                    }
                    .buttonStyle(.plain)
                    .help("Rescan build, mods, saves, and logs")
                }

                if let ctrl = vm.connectedControllers.first {
                    HStack(spacing: 6) {
                        Image(systemName: ctrl.controllerSymbol)
                            .font(.system(size: 10.5))
                            .foregroundStyle(TavernTheme.accentYellow)
                        Text(ctrl.shortName)
                            .font(.system(size: 10.5))
                            .foregroundStyle(TavernTheme.textMuted)
                            .lineLimit(1)
                        Spacer()
                        if let pct = ctrl.batteryPercent {
                            HStack(spacing: 3) {
                                Image(systemName: ctrl.batterySymbol)
                                    .font(.system(size: 10))
                                Text("\(pct)%")
                                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            }
                            .foregroundStyle(pct <= 20 ? TavernTheme.danger : TavernTheme.textMuted)
                        }
                    }
                } else {
                    HStack(spacing: 6) {
                        Image(systemName: "keyboard.fill")
                            .font(.system(size: 10.5))
                            .foregroundStyle(TavernTheme.textMuted)
                        Text("Keyboard & Mouse")
                            .font(.system(size: 10.5))
                            .foregroundStyle(TavernTheme.textMuted)
                    }
                }
            }
            .padding(16)
        }
        .frame(width: 230)
        .background(TavernTheme.bgSidebar)
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 1)
        }
    }

    private func sidebarRow(tab: SidebarTab, title: String, icon: String, isGameEntry: Bool = false) -> some View {
        let active = vm.selectedTab == tab
        return Button {
            vm.selectedTab = tab
            if tab == .logs { vm.refreshLogs() }
            if tab == .mods { vm.refreshMods() }
            if tab == .saves { vm.refreshSaves() }
        } label: {
            HStack(spacing: 12) {
                if isGameEntry,
                   let url = Bundle.module.url(forResource: "AppIcon", withExtension: "png"),
                   let img = NSImage(contentsOf: url) {
                    Image(nsImage: img)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 22, height: 22)
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .medium))
                        .frame(width: 20)
                        .foregroundStyle(active ? TavernTheme.accentYellow : TavernTheme.textMuted)
                }

                Text(title)
                    .font(.system(size: 13, weight: active ? .bold : .medium))
                    .foregroundStyle(active ? .white : TavernTheme.textSecondary)
                    .lineLimit(1)

                Spacer()

                if tab == .setup && vm.repoStatus.behindCount > 0 {
                    Text("\(vm.repoStatus.behindCount)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(TavernTheme.accentYellow)
                        .clipShape(Capsule())
                }
            }
            .padding(.leading, 20)
            .padding(.trailing, 14)
            .padding(.vertical, 10)
            .background(active ? Color.white.opacity(0.07) : Color.clear)
            .overlay(alignment: .leading) {
                // Flush-left accent yellow bar on selected item
                if active {
                    Rectangle()
                        .fill(TavernTheme.accentYellow)
                        .frame(width: 4)
                }
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var mainContent: some View {
        switch vm.selectedTab {
        case .play:
            PlayHubView()
        case .optimizer:
            HardwareOptimizerView()
        case .settings:
            SettingsView()
        case .mods:
            ModManagerView()
        case .saves:
            SaveManagerView()
        case .setup:
            SetupBuildView()
        case .logs:
            LogViewerView()
        }
    }
}
