import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ModManagerView: View {
    @EnvironmentObject var vm: TavernViewModel
    @State private var isDropTargeted = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                viseStatusCard
                installDropZone
                modListSection
            }
            .padding(.horizontal, 24)
            .padding(.top, 38)
            .padding(.bottom, 24)
        }
        .background(TavernTheme.bgRoot)
        .onAppear { vm.refreshMods() }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("VISE Mod Manager")
                    .font(.system(size: 22, weight: .bold))
                Text("Install, update, and toggle VISE plugins (.asi), Luau scripts (.luau), and native mods safely.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(TavernTheme.textSecondary)
            }
            Spacer()
            Button {
                vm.refreshMods()
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(TavernSecondaryButtonStyle())
        }
    }

    private var viseStatusCard: some View {
        TavernCard(
            title: "VISE Framework Status",
            subtitle: vm.viseInfo.binDir.isEmpty ? "Configure your vodka-macos folder in Setup & Update first." : vm.viseInfo.binDir,
            trailing: AnyView(
                StatusPill(
                    text: vm.viseInfo.isInstalled ? (vm.viseInfo.isEnabled ? "VISE Active" : "VISE Paused") : "Not Installed",
                    color: vm.viseInfo.isInstalled ? (vm.viseInfo.isEnabled ? TavernTheme.success : TavernTheme.warning) : TavernTheme.textSecondary
                )
            )
        ) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    if !vm.viseInfo.isInstalled {
                        Button {
                            vm.installOrUpdateVise()
                        } label: {
                            Label(
                                vm.viseInfo.latestGitHubVersion.map { "Install Latest VISE (\($0))" } ?? "Install Latest VISE",
                                systemImage: "arrow.down.circle.fill"
                            )
                        }
                        .buttonStyle(TavernPrimaryButtonStyle())
                        .disabled(vm.isBusy || vm.config.vodkaRepoPath.isEmpty)
                    } else {
                        Toggle(isOn: Binding(
                            get: { vm.viseInfo.isEnabled },
                            set: { vm.toggleViseCore($0) }
                        )) {
                            Text("Enable VISE Loader")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .toggleStyle(.switch)
                        .tint(TavernTheme.accentYellow)

                        Spacer()

                        Button {
                            vm.installOrUpdateVise()
                        } label: {
                            Label(
                                vm.viseInfo.latestGitHubVersion.map { "Update VISE (\($0))" } ?? "Check / Update VISE",
                                systemImage: "arrow.triangle.2.circlepath"
                            )
                        }
                        .buttonStyle(TavernSecondaryButtonStyle())
                        .disabled(vm.isBusy)
                    }
                }

                if vm.viseInfo.isInstalled {
                    HStack(spacing: 8) {
                        openFolderButton("Plugins", path: vm.viseInfo.pluginsDir)
                        openFolderButton("Scripts", path: vm.viseInfo.scriptsDir)
                        openFolderButton("Mods", path: vm.viseInfo.modsDir)
                        openFolderButton("VISE Root", path: vm.viseInfo.binDir)
                    }
                }
            }
        }
    }

    private func openFolderButton(_ title: String, path: String) -> some View {
        Button {
            try? FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
            NSWorkspace.shared.open(URL(fileURLWithPath: path))
        } label: {
            Label(title, systemImage: "folder")
        }
        .buttonStyle(TavernSecondaryButtonStyle())
    }

    private var installDropZone: some View {
        VStack(spacing: 10) {
            Image(systemName: "square.and.arrow.down.on.square.fill")
                .font(.system(size: 26))
                .foregroundStyle(isDropTargeted ? TavernTheme.accentYellow : TavernTheme.vodkaOrange)
            Text("Drag & drop mod files here (.zip, .asi, .luau, or folder)")
                .font(.system(size: 13.5, weight: .semibold))
            Text("If VISE isn't installed yet, Tavern will automatically install the latest VISE release first.")
                .font(.system(size: 11.5))
                .foregroundStyle(TavernTheme.textSecondary)
            Button("Choose Mod File / Archive...") {
                let panel = NSOpenPanel()
                panel.allowsMultipleSelection = true
                panel.canChooseFiles = true
                panel.canChooseDirectories = true
                if panel.runModal() == .OK, !panel.urls.isEmpty {
                    vm.installModFiles(panel.urls)
                }
            }
            .buttonStyle(TavernPrimaryButtonStyle())
            .disabled(vm.isBusy || vm.config.vodkaRepoPath.isEmpty)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(isDropTargeted ? TavernTheme.accentYellowDim : TavernTheme.bgCard)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(
                    isDropTargeted ? TavernTheme.accentYellow : TavernTheme.borderStrong,
                    style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])
                )
        )
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            var urls: [URL] = []
            let group = DispatchGroup()
            for p in providers {
                group.enter()
                p.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    if let data = item as? Data, let url = URL(dataRepresentation: data, relativeTo: nil) {
                        urls.append(url)
                    } else if let url = item as? URL {
                        urls.append(url)
                    }
                    group.leave()
                }
            }
            group.notify(queue: .main) {
                if !urls.isEmpty { vm.installModFiles(urls) }
            }
            return true
        }
    }

    private var modListSection: some View {
        TavernCard(
            title: "Installed Mods (\(vm.viseInfo.items.count))",
            subtitle: "Toggle any plugin, script, or mod off cleanly without deleting it (uses VISE's .off convention)."
        ) {
            if vm.viseInfo.items.isEmpty {
                Text("No plugins, Luau scripts, or native mods found yet. Drop a .zip / .asi / .luau above to install your first mod.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(TavernTheme.textMuted)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 8) {
                    ForEach(vm.viseInfo.items) { item in
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 7) {
                                    Text(item.name)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(item.isEnabled ? TavernTheme.textPrimary : TavernTheme.textMuted)
                                    Text(item.category.rawValue)
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(TavernTheme.accentYellow)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(TavernTheme.accentYellowDim)
                                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                                }
                                Text(item.path)
                                    .font(.system(size: 10.5, design: .monospaced))
                                    .foregroundStyle(TavernTheme.textMuted)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { item.isEnabled },
                                set: { vm.toggleMod(item, enable: $0) }
                            ))
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .tint(TavernTheme.accentYellow)

                            Button {
                                vm.deleteMod(item)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(TavernTheme.danger.opacity(0.85))
                            }
                            .buttonStyle(.plain)
                            .help("Move mod to Trash")
                        }
                        .padding(10)
                        .background(TavernTheme.bgInput)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
            }
        }
    }
}
