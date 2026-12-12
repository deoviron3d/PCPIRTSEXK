import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject private var library: LibraryStore
    @State private var showAdd = false
    @State private var playing: GameEntry?
    @State private var handingOff: GameEntry?
    @State private var query = ""
    @State private var showManagement = false

    /// Most recently played first, then most recently added.
    private var visible: [GameEntry] {
        let sorted = library.games.sorted {
            ($0.lastPlayed ?? $0.addedAt) > ($1.lastPlayed ?? $1.addedAt)
        }
        let q = query.trimmingCharacters(in: .whitespaces)
        return q.isEmpty ? sorted : sorted.filter { $0.title.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if library.games.isEmpty {
                    emptyState
                } else {
                    List {
                        ForEach(visible) { game in
                            Button { open(game) } label: { row(game) }
                                .buttonStyle(.plain)
                                .swipeActions {
                                    Button(role: .destructive) {
                                        library.remove(id: game.id)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                                .contextMenu {
                                    Button {
                                        LayoutStore.reset(game.id)
                                    } label: {
                                        Label("Reset touch layout", systemImage: "arrow.counterclockwise")
                                    }
                                    Button(role: .destructive) {
                                        library.remove(id: game.id)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                }
            }
            .navigationTitle("PortDeck")
            .searchable(text: $query, prompt: "Search games")
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button { showManagement = true } label: { Image(systemName: "slider.horizontal.3") }
                        .accessibilityLabel("Game management")
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Add game")
                }
            }
            .sheet(isPresented: $showAdd) { AddGameView() }
            .sheet(isPresented: $showManagement) { NavigationStack { ManagementView() }.environmentObject(library) }
            .alert("Library storage issue", isPresented: Binding(
                get: { library.persistenceError != nil },
                set: { if !$0 { library.clearPersistenceError() } }
            )) {
                Button("OK") { library.clearPersistenceError() }
            } message: {
                Text(library.persistenceError ?? "")
            }
            .sheet(item: $handingOff) { HandoffSheet(game: $0) }
            .fullScreenCover(item: $playing) { game in
                PlayerView(game: game, onBookmarkRefreshed: { freshBookmark in
                    var updated = library.games.first(where: { $0.id == game.id }) ?? game
                    updated.bookmark = freshBookmark
                    library.update(updated)
                }, onSettingsChanged: { newSettings in
                    var updated = library.games.first(where: { $0.id == game.id }) ?? game
                    updated.settings = newSettings
                    library.update(updated)
                })
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "gamecontroller")
                .font(.system(size: 44))
                .foregroundColor(.secondary)
            Text("No games yet").font(.headline)
            Text("Tap + to add a game folder and choose which core runs it.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }

    private func open(_ game: GameEntry) {
        var g = game
        g.lastPlayed = Date()
        library.update(g)
        if RuntimeRegistry.descriptor(for: g.runtimeID)?.handoff != nil {
            handingOff = g
        } else {
            playing = g
        }
    }

    private func row(_ game: GameEntry) -> some View {
        let isHandoff = RuntimeRegistry.descriptor(for: game.runtimeID)?.handoff != nil
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(game.title).font(.headline)
                Text(RuntimeRegistry.descriptor(for: game.runtimeID)?.title ?? game.runtimeID)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: isHandoff ? "arrow.up.forward.app" : "play.fill")
                .foregroundColor(.accentColor)
        }
        .contentShape(Rectangle())
    }
}

struct AddGameView: View {
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var runtimeID = RuntimeRegistry.all[0].id
    @State private var libraryName = ""
    @State private var exeName = ""
    @State private var scheme = ""
    @State private var appName = ""
    @State private var bookmark: Data?
    @State private var pickedName: String?
    @State private var picking = false

    private var descriptor: RuntimeDescriptor? { RuntimeRegistry.descriptor(for: runtimeID) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Game") {
                    TextField("Title", text: $title)
                    Button {
                        picking = true
                    } label: {
                        HStack {
                            Text(pickedName ?? "Choose game folder or file")
                            Spacer()
                            Image(systemName: "folder")
                        }
                    }
                }
                Section("Core") {
                    Picker("Runtime", selection: $runtimeID) {
                        ForEach(RuntimeRegistry.all) { Text($0.title).tag($0.id) }
                    }
                    if let d = descriptor {
                        Text(d.summary).font(.footnote).foregroundColor(.secondary)
                        if d.needsLibrary {
                            TextField("Framework name (e.g. MyCore)", text: $libraryName)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                        if let h = d.handoff {
                            if h.allowsCustomName {
                                TextField("App name", text: $appName)
                            }
                            TextField("Executable inside the folder (optional)", text: $exeName)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                            TextField("URL scheme for this game (optional)", text: $scheme)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                    }
                }
            }
            .navigationTitle("Add game")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { save() }.disabled(!canSave)
                }
            }
            .fileImporter(isPresented: $picking, allowedContentTypes: [.folder, .item]) { result in
                guard case .success(let url) = result else { return }
                let ok = url.startAccessingSecurityScopedResource()
                defer { if ok { url.stopAccessingSecurityScopedResource() } }
                bookmark = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
                pickedName = url.lastPathComponent
                if title.isEmpty { title = url.deletingPathExtension().lastPathComponent }
            }
        }
    }

    private var canSave: Bool {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { return false }
        if descriptor?.needsLibrary == true { return !libraryName.isEmpty }
        return true
    }

    private func save() {
        let h = descriptor?.handoff
        let entry = GameEntry(
            title: title.trimmingCharacters(in: .whitespaces),
            runtimeID: runtimeID,
            libraryName: descriptor?.needsLibrary == true ? libraryName : nil,
            bookmark: bookmark,
            exeName: h != nil && !exeName.isEmpty ? exeName : nil,
            handoffScheme: h != nil && !scheme.isEmpty ? scheme : nil,
            handoffAppName: h?.allowsCustomName == true && !appName.isEmpty ? appName : nil
        )
        library.add(entry)
        dismiss()
    }
}
