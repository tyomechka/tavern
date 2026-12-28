import AppKit
import SwiftUI

struct SaveManagerView: View {
    @EnvironmentObject var vm: TavernViewModel
    @State private var backupLabel = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                activeSaveCard
                backupsCard
            }
            .padding(.horizontal, 24)
            .padding(.top, 38)
            .padding(.bottom, 24)
        }
        .background(TavernTheme.bgRoot)
        .onAppear { vm.refreshSaves() }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Save File Manager")
                    .font(.system(size: 22, weight: .bold))
                Text("Inspect your active save folder, create timestamped backups, and safely restore snapshots.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(TavernTheme.textSecondary)
            }
            Spacer()
            Button {
                vm.refreshSaves()
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(TavernSecondaryButtonStyle())
        }
    }

    private var activeSaveCard: some View {
        let saveDir = vm.activeSaveDir
        let exists = FileManager.default.fileExists(atPath: saveDir)

        return TavernCard(
            title: "Active Save & Profile Data",
            subtitle: "Backups include saves/, storage/, and settings.ini (resolves symlinks cleanly; excludes temp/ & crash logs).",
            trailing: AnyView(
                StatusPill(
                    text: exists ? "Saves Found" : "No Saves Yet",
                    color: exists ? TavernTheme.success : TavernTheme.warning
                )
            )
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text(saveDir)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(TavernTheme.textPrimary)
                    .textSelection(.enabled)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(TavernTheme.bgInput)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                HStack(spacing: 10) {
                    TextField("Optional backup note (e.g. before-modding)", text: $backupLabel)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 320)

                    Button {
                        vm.backupSavesNow(label: backupLabel)
                        backupLabel = ""
                    } label: {
                        Label("Create Backup", systemImage: "archivebox.fill")
                    }
                    .buttonStyle(TavernPrimaryButtonStyle())
                    .disabled(!exists || vm.isBusy)

                    Button {
                        if exists {
                            NSWorkspace.shared.open(URL(fileURLWithPath: saveDir))
                        } else {
                            let parent = (saveDir as NSString).deletingLastPathComponent
                            NSWorkspace.shared.open(URL(fileURLWithPath: parent))
                        }
                    } label: {
                        Label("Open in Finder", systemImage: "folder")
                    }
                    .buttonStyle(TavernSecondaryButtonStyle())
                }
            }
        }
    }

    private var backupsCard: some View {
        TavernCard(
            title: "Saved Backups (\(vm.saveBackups.count))",
            subtitle: "Stored in \(SaveManagerService.backupsRoot). Restoring automatically snapshots your current saves first.",
            trailing: AnyView(
                Button("Open Backups Folder") {
                    try? FileManager.default.createDirectory(atPath: SaveManagerService.backupsRoot, withIntermediateDirectories: true)
                    NSWorkspace.shared.open(URL(fileURLWithPath: SaveManagerService.backupsRoot))
                }
                .buttonStyle(TavernSecondaryButtonStyle())
            )
        ) {
            if vm.saveBackups.isEmpty {
                Text("No backups yet. Click 'Create Backup' above to archive your current save files.")
                    .font(.system(size: 12.5))
                    .foregroundStyle(TavernTheme.textMuted)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 8) {
                    ForEach(vm.saveBackups) { entry in
                        HStack(spacing: 12) {
                            Image(systemName: "doc.zipper")
                                .font(.system(size: 18))
                                .foregroundStyle(TavernTheme.accentYellow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.name)
                                    .font(.system(size: 13, weight: .semibold))
                                Text("\(entry.createdAt.formatted(date: .abbreviated, time: .shortened)) • \(ByteCountFormatter.string(fromByteCount: entry.sizeBytes, countStyle: .file))")
                                    .font(.system(size: 11))
                                    .foregroundStyle(TavernTheme.textSecondary)
                            }
                            Spacer()
                            Button("Restore") {
                                vm.restoreSaveBackup(entry)
                            }
                            .buttonStyle(TavernSecondaryButtonStyle())
                            .disabled(vm.isBusy)

                            Button {
                                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: entry.path)])
                            } label: {
                                Image(systemName: "magnifyingglass")
                            }
                            .buttonStyle(TavernSecondaryButtonStyle())
                            .help("Reveal in Finder")

                            Button {
                                vm.deleteSaveBackup(entry)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(TavernTheme.danger)
                            }
                            .buttonStyle(.plain)
                            .help("Move backup to Trash")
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
