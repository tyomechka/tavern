import AppKit
import SwiftUI

struct LogViewerView: View {
    enum LogFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case errors = "Errors / Warnings"
        case fps = "FPS / Perf"
        case antiLag = "Anti-Lag"
        case frameGen = "Frame Gen"
        var id: String { rawValue }
    }

    @EnvironmentObject var vm: TavernViewModel
    @State private var filter: LogFilter = .all
    @State private var searchText = ""

    private var filteredContent: String {
        let lines = vm.selectedLogContent.components(separatedBy: .newlines)
        let narrowed = lines.filter { line in
            let lower = line.lowercased()
            let matchesFilter: Bool = {
                switch filter {
                case .all: return true
                case .errors: return lower.contains("error") || lower.contains("warn") || lower.contains("panic") || lower.contains("fault") || lower.contains("stall")
                case .fps: return lower.contains("fps") || lower.contains("frame") || lower.contains("hitch") || lower.contains("draws")
                case .antiLag: return lower.contains("anti_lag") || lower.contains("anti-lag") || lower.contains("input->gpu")
                case .frameGen: return lower.contains("redstone") || lower.contains("fsr4") || lower.contains("framegen") || lower.contains("pacing") || lower.contains("metalfx")
                }
            }()
            if !matchesFilter { return false }
            if searchText.trimmingCharacters(in: .whitespaces).isEmpty { return true }
            return lower.contains(searchText.lowercased())
        }
        return narrowed.joined(separator: "\n")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Session Logs & Diagnostics")
                        .font(.system(size: 22, weight: .bold))
                    Text("Inspect run logs, runtime FPS telemetry, Anti-Lag metrics, and errors.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(TavernTheme.textSecondary)
                }
                Spacer()
                Button {
                    vm.refreshLogs()
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .buttonStyle(TavernSecondaryButtonStyle())
            }
            .padding(.horizontal, 24)
            .padding(.top, 38)
            .padding(.bottom, 20)

            Divider().background(TavernTheme.border)

            HStack(spacing: 0) {
                // Log file list
                List(vm.logs, selection: $vm.selectedLogId) { item in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(item.name)
                                .font(.system(size: 12, weight: .semibold))
                                .lineLimit(1)
                            Spacer()
                            Text(item.sourceLabel)
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(TavernTheme.accentYellow)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(TavernTheme.accentYellowDim)
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                        }
                        Text("\(item.modifiedAt.formatted(date: .abbreviated, time: .shortened)) • \(ByteCountFormatter.string(fromByteCount: item.sizeBytes, countStyle: .file))")
                            .font(.system(size: 10.5))
                            .foregroundStyle(TavernTheme.textMuted)
                    }
                    .padding(.vertical, 3)
                    .tag(item.id)
                }
                .listStyle(.sidebar)
                .scrollContentBackground(.hidden)
                .background(TavernTheme.bgSidebar)
                .frame(width: 265)
                .onChange(of: vm.selectedLogId) { _, _ in
                    vm.loadSelectedLog()
                }

                Divider().background(TavernTheme.border)

                // Log viewer pane
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        ForEach(LogFilter.allCases) { f in
                            let on = filter == f
                            Button(f.rawValue) { filter = f }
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
                        Spacer()
                        TextField("Search log...", text: $searchText)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 170)
                        Button("Copy") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(filteredContent, forType: .string)
                            vm.showToast("Copied filtered log")
                        }
                        .buttonStyle(TavernSecondaryButtonStyle())
                        if let path = vm.selectedLogId {
                            Button("Finder") {
                                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
                            }
                            .buttonStyle(TavernSecondaryButtonStyle())
                        }
                    }

                    ScrollView([.vertical, .horizontal]) {
                        Text(filteredContent.isEmpty ? "No matching log lines." : filteredContent)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundStyle(Color(hex: 0xD8D8E0))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                    }
                    .background(TavernTheme.bgInput)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(TavernTheme.border, lineWidth: 1))
                }
                .padding(16)
            }
        }
        .background(TavernTheme.bgRoot)
        .onAppear { vm.refreshLogs() }
    }
}
