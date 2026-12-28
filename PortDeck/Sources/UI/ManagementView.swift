import SwiftUI

struct ManagementView: View {
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var compatibility = CompatibilityStore()
    @StateObject private var backups = SaveBackupStore()
    @StateObject private var downloads = DownloadQueue()
    @State private var selectedGameID: UUID?
    @State private var backupFilterGameID: UUID?
    @State private var showDownloadForm = false
    @State private var downloadFilter = "All"
    @State private var shareURL: URL?
    @State private var backupToRestore: SaveBackup?
    @State private var backupToDelete: SaveBackup?
    @State private var saveOperationInProgress = false
    @State private var errorMessage: String?

    private var selectedGame: GameEntry? { library.games.first(where: { $0.id == selectedGameID }) }

    var body: some View {
        TabView {
            compatibilityTab
                .tabItem { Label("Compatibility", systemImage: "checkmark.seal") }
            savesTab
                .tabItem { Label("Saves", systemImage: "externaldrive") }
            downloadsTab
                .tabItem { Label("Downloads", systemImage: "arrow.down.circle") }
            diagnosticsTab
                .tabItem { Label("Diagnostics", systemImage: "stethoscope") }
        }
        .navigationTitle("Game Management")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        .sheet(isPresented: $showDownloadForm) {
            DownloadAddView(queue: downloads)
        }
        .confirmationDialog("Restore this backup?", isPresented: Binding(
            get: { backupToRestore != nil }, set: { if !$0 { backupToRestore = nil } }
        ), titleVisibility: .visible) {
            Button("Restore and replace current data", role: .destructive) {
                if let backup = backupToRestore { performRestore(backup) }
                backupToRestore = nil
            }
            Button("Cancel", role: .cancel) { backupToRestore = nil }
        } message: {
            Text("The current selected game file or folder will be replaced by the backup snapshot.")
        }
        .confirmationDialog("Delete this backup?", isPresented: Binding(
            get: { backupToDelete != nil }, set: { if !$0 { backupToDelete = nil } }
        ), titleVisibility: .visible) {
            Button("Delete backup", role: .destructive) {
                if let backup = backupToDelete {
                    do { try backups.delete(backup) }
                    catch { errorMessage = error.localizedDescription }
                }
                backupToDelete = nil
            }
            Button("Cancel", role: .cancel) { backupToDelete = nil }
        } message: {
            Text("This permanently deletes the selected local backup.")
        }
        .alert("PortDeck", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
    }

    private var compatibilityTab: some View {
        NavigationStack {
            List {
                if library.games.isEmpty {
                    Text("Add a game to track compatibility.").foregroundStyle(.secondary)
                }
                ForEach(library.games) { game in
                    NavigationLink {
                        CompatibilityEditor(game: game, store: compatibility)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(game.title)
                            let record = compatibility.record(for: game.id)
                            Text(record.status.title)
                                .font(.caption).foregroundStyle(.secondary)
                            Text(compatibilityEvidenceSummary(record))
                                .font(.caption2).foregroundStyle(.tertiary)
                            Text("Updated " + record.updatedAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption2).foregroundStyle(.tertiary)
                        }
                    }
                }
            }
            .navigationTitle("Compatibility")
        }
    }

    private func compatibilityEvidenceSummary(_ record: CompatibilityRecord) -> String {
        let values = [
            record.deviceModel,
            record.osVersion.map { "iOS " + $0 },
            record.runtimeVersion,
            record.graphicsBackend
        ].compactMap { value -> String? in
            guard let value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return value
        }
        return values.isEmpty ? "No environment details recorded" : values.joined(separator: " · ")
    }

    private var savesTab: some View {
        NavigationStack {
            List {
                if library.games.isEmpty {
                    Text("Add a game folder before creating a backup.").foregroundStyle(.secondary)
                } else {
                    Section("Game") {
                        Picker("Select game", selection: $selectedGameID) {
                            Text("Choose a game").tag(Optional<UUID>.none)
                            ForEach(library.games) { game in Text(game.title).tag(Optional(game.id)) }
                        }
                        if let game = selectedGame {
                            Button { createBackup(game) } label: {
                                if saveOperationInProgress {
                                    Label("Creating backup…", systemImage: "hourglass")
                                } else {
                                    Label("Back up selected game folder", systemImage: "plus.square.on.square")
                                }
                            }
                            .disabled(saveOperationInProgress)
                        }
                        Text("Backups are full snapshots of the selected file or folder, not just an emulator's internal save slot. Ensure you have enough free storage.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section {
                    HStack {
                        Label("\(backups.backups.count) snapshots", systemImage: "externaldrive.fill")
                        Spacer()
                        Text(ByteCountFormatter.string(fromByteCount: backups.backups.reduce(Int64(0)) { $0 + $1.byteCount }, countStyle: .file))
                            .foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                    Picker("Show backups", selection: $backupFilterGameID) {
                        Text("All games").tag(Optional<UUID>.none)
                        ForEach(library.games) { game in Text(game.title).tag(Optional(game.id)) }
                    }
                    .pickerStyle(.menu)
                } header: {
                    Text("Backup storage")
                }
                Section("Available backups") {
                    let visible = backups.backups.filter { backupFilterGameID == nil || $0.gameID == backupFilterGameID }
                    if visible.isEmpty { Text("No backups for this selection.").foregroundStyle(.secondary) }
                    ForEach(visible) { backup in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(backup.sourceName).font(.headline)
                                Spacer()
                                if library.games.contains(where: { $0.id == backup.gameID }) {
                                    Label("Linked", systemImage: "link")
                                        .font(.caption2).foregroundStyle(.secondary)
                                } else {
                                    Label("Orphaned", systemImage: "exclamationmark.triangle")
                                        .font(.caption2).foregroundStyle(.orange)
                                }
                            }
                            if let owner = library.games.first(where: { $0.id == backup.gameID }) {
                                Text(owner.title).font(.subheadline)
                            }
                            Text("\(backup.createdAt.formatted(date: .abbreviated, time: .shortened)) · \(ByteCountFormatter.string(fromByteCount: backup.byteCount, countStyle: .file))")
                                .font(.caption).foregroundStyle(.secondary)
                            HStack {
                                Button("Restore") { backupToRestore = backup }
                                    .disabled(saveOperationInProgress || !library.games.contains(where: { $0.id == backup.gameID }))
                                Spacer()
                                Button("Delete", role: .destructive) { backupToDelete = backup }
                                    .disabled(saveOperationInProgress)
                            }
                            .font(.subheadline)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Save Backups")
        }
    }

    private var visibleDownloads: [DownloadItem] {
        guard downloadFilter != "All",
              let state = DownloadItem.State(rawValue: downloadFilter.lowercased()) else {
            return downloads.items
        }
        return downloads.items.filter { $0.state == state }
    }

    private var downloadsTab: some View {
        NavigationStack {
            List {
                Section {
                    Button { showDownloadForm = true } label: { Label("Add download", systemImage: "plus.circle.fill") }
                    Text("Downloads are user-supplied HTTP/HTTPS URLs. PortDeck does not fetch copyrighted game content or keys. Completed files are saved in PortDeck's Downloads folder.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section {
                    HStack(spacing: 0) {
                        downloadCount("Queued", state: .queued)
                        Spacer()
                        downloadCount("Active", state: .downloading)
                        Spacer()
                        downloadCount("Done", state: .completed)
                        Spacer()
                        downloadCount("Failed", state: .failed)
                    }
                    Picker("Show", selection: $downloadFilter) {
                        ForEach(["All", "Queued", "Downloading", "Completed", "Failed", "Cancelled"], id: \.self) { value in
                            Text(value).tag(value)
                        }
                    }
                    .pickerStyle(.menu)
                } header: {
                    Text("Download activity")
                }
                Section("Queue") {
                    if visibleDownloads.isEmpty {
                        Text(downloads.items.isEmpty ? "The queue is empty." : "No downloads match this filter.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(visibleDownloads) { item in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(item.title).font(.headline)
                            HStack(spacing: 6) {
                                downloadStateIcon(item.state)
                                Text(item.state.rawValue.capitalized)
                                if let host = item.remoteURL.host { Text("· \(host)") }
                                if let filename = item.localFilename { Text("· \(filename)") }
                            }
                            .font(.caption).foregroundStyle(.secondary)
                            Text(item.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption2).foregroundStyle(.tertiary)
                            if item.state == .downloading {
                                if item.progress > 0 { ProgressView(value: item.progress) }
                                else { ProgressView() }
                                Text(item.progress > 0 ? "\(Int(item.progress * 100))% transferred" : "Downloading…")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            if let message = item.errorMessage { Text(message).font(.caption).foregroundStyle(.red) }
                            if item.state == .completed, let fileURL = downloads.localURL(for: item) {
                                ShareLink(item: fileURL) { Label("Export downloaded file", systemImage: "square.and.arrow.up") }
                                    .font(.subheadline)
                            }
                            HStack {
                                if item.state == .failed || item.state == .cancelled { Button("Retry") { downloads.retry(item.id) } }
                                if item.state == .downloading { Button("Cancel") { downloads.cancel() } }
                                Spacer()
                                Button("Remove", role: .destructive) { downloads.remove(item.id) }
                            }
                            .font(.subheadline)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Downloads")
        }
    }

    @ViewBuilder
    private func downloadCount(_ title: String, state: DownloadItem.State) -> some View {
        VStack(spacing: 2) {
            Text("\(downloads.items.filter { $0.state == state }.count)")
                .font(.headline.monospacedDigit())
            Text(title).font(.caption2).foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func downloadStateIcon(_ state: DownloadItem.State) -> some View {
        switch state {
        case .queued: Image(systemName: "clock").foregroundStyle(.secondary)
        case .downloading: Image(systemName: "arrow.down.circle.fill").foregroundStyle(.blue)
        case .completed: Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
        case .failed: Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.red)
        case .cancelled: Image(systemName: "xmark.circle").foregroundStyle(.secondary)
        }
    }

    private var diagnosticsTab: some View {
        NavigationStack {
            List {
                Section("Diagnostic export") {
                    Text("Exports PortDeck runtime, file-access, download, save-backup and compatibility events. The export excludes game content and save files.")
                        .font(.footnote).foregroundStyle(.secondary)
                    Button { exportDiagnostics() } label: { Label("Create diagnostic log", systemImage: "doc.text") }
                    if let shareURL {
                        ShareLink(item: shareURL) { Label("Share diagnostic log", systemImage: "square.and.arrow.up") }
                    }
                }
                Section("Runtime safety") {
                    Label("Unknown runtimes are blocked instead of launching the demo renderer.", systemImage: "checkmark.shield")
                    Label("Separate-app runtimes remain hand-off only.", systemImage: "arrow.up.forward.app")
                    Label("Native framework startup errors are reported and cleaned up.", systemImage: "exclamationmark.triangle")
                }
            }
            .navigationTitle("Diagnostics")
        }
    }

    private func createBackup(_ game: GameEntry) {
        guard !saveOperationInProgress else { return }
        saveOperationInProgress = true
        Task {
            defer { saveOperationInProgress = false }
            do {
                try await backups.createBackup(for: game)
                errorMessage = "Backup created successfully."
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func performRestore(_ backup: SaveBackup) {
        guard let game = library.games.first(where: { $0.id == backup.gameID }) else {
            errorMessage = "The original library entry no longer exists."
            return
        }
        guard !saveOperationInProgress else { return }
        saveOperationInProgress = true
        Task {
            defer { saveOperationInProgress = false }
            do {
                try await backups.restore(backup, to: game)
                errorMessage = "Backup restored successfully."
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func exportDiagnostics() {
        do { shareURL = try Diagnostics.shared.exportURL() }
        catch { errorMessage = error.localizedDescription }
    }
}

private struct CompatibilityEditor: View {
    let game: GameEntry
    @ObservedObject var store: CompatibilityStore
    @State private var status: CompatibilityStatus = .untested
    @State private var notes = ""
    @State private var runtimeVersion = ""
    @State private var gameBuild = ""
    @State private var deviceModel = ""
    @State private var osVersion = ""
    @State private var graphicsBackend = ""
    @State private var settingsSummary = ""
    @State private var loaded = false
    @State private var savedMessage: String?

    var body: some View {
        List {
            Section("Observed result") {
                Picker("Status", selection: $status) {
                    ForEach(CompatibilityStatus.allCases) { Text($0.title).tag($0) }
                }
                TextField("Runtime / core version", text: $runtimeVersion)
                TextField("Game build / version", text: $gameBuild)
            }
            Section("Test environment") {
                TextField("Device model", text: $deviceModel)
                TextField("iOS version", text: $osVersion)
                TextField("Graphics backend", text: $graphicsBackend)
                TextField("Relevant settings", text: $settingsSummary, axis: .vertical)
                    .lineLimit(2...4)
                Text("Record the exact environment used. Leave unknown values blank; do not infer compatibility from another device or configuration.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Evidence and notes") {
                TextEditor(text: $notes).frame(minHeight: 120)
                if let savedMessage {
                    Label(savedMessage, systemImage: "checkmark.circle")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            Section {
                Button("Save compatibility evidence") {
                    let existing = store.record(for: game.id)
                    store.update(CompatibilityRecord(
                        id: existing.id, gameID: game.id, status: status, notes: notes,
                        runtimeVersion: runtimeVersion,
                        gameBuild: cleaned(gameBuild), deviceModel: cleaned(deviceModel),
                        osVersion: cleaned(osVersion), graphicsBackend: cleaned(graphicsBackend),
                        settingsSummary: cleaned(settingsSummary)
                    ))
                    savedMessage = "Evidence saved · " + Date.now.formatted(date: .abbreviated, time: .shortened)
                }
            } footer: {
                Text("Status is a manual report, not an automatic guarantee that the game works.")
            }
        }
        .navigationTitle(game.title)
        .onAppear {
            guard !loaded else { return }
            let record = store.record(for: game.id)
            status = record.status
            notes = record.notes
            runtimeVersion = record.runtimeVersion
            gameBuild = record.gameBuild ?? ""
            deviceModel = record.deviceModel ?? ""
            osVersion = record.osVersion ?? ""
            graphicsBackend = record.graphicsBackend ?? ""
            settingsSummary = record.settingsSummary ?? ""
            loaded = true
        }
    }

    private func cleaned(_ value: String) -> String? {
        let result = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return result.isEmpty ? nil : result
    }
}

private struct DownloadAddView: View {
    @ObservedObject var queue: DownloadQueue
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var url = ""
    @State private var sha256 = ""
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                Section("Download source") {
                    TextField("Name", text: $title)
                    TextField("HTTPS URL", text: $url).textInputAutocapitalization(.never).keyboardType(.URL).autocorrectionDisabled()
                    TextField("Expected SHA-256 (optional)", text: $sha256).textInputAutocapitalization(.never).autocorrectionDisabled()
                }
                Section { Text("Only download files you have the right to access. A checksum is strongly recommended when the publisher provides one.").font(.footnote).foregroundStyle(.secondary) }
            }
            .navigationTitle("New Download")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Queue") {
                        do {
                            guard let parsed = URL(string: url.trimmingCharacters(in: .whitespacesAndNewlines)) else { throw RuntimeError.message("Enter a valid URL.") }
                            try queue.enqueue(title: title.isEmpty ? parsed.lastPathComponent : title, url: parsed,
                                              expectedSHA256: sha256.isEmpty ? nil : sha256)
                            dismiss()
                        } catch { errorMessage = error.localizedDescription }
                    }
                    .disabled(url.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .alert("Could not queue download", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
        }
    }
}

