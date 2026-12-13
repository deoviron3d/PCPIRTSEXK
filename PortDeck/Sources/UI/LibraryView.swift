import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject private var library: LibraryStore
    @State private var showAdd = false
    @State private var playing: GameEntry?
    @State private var handingOff: GameEntry?
    @State private var query = ""
    @State private var showManagement = false
    @State private var favoritesOnly = false
    @State private var selectedCategory = "All categories"
    @State private var editingGame: GameEntry?
    @State private var deletingGame: GameEntry?
    @State private var isExportingLibrary = false
    @State private var showExportConfirmation = false
    @State private var exportDocument: MadeiraLibraryExportDocument?
    @State private var exportError: String?
    @State private var importingMadeira = false
    @State private var madeiraReview: MadeiraDiscoveryImport?
    @State private var madeiraImportError: String?

    private var categories: [String] {
        Array(Set(library.games.compactMap { $0.category?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty })).sorted()
    }

    /// Most recently played first, then most recently added; ties are stable by title and ID.
    private var visible: [GameEntry] {
        GameLibraryQuery.apply(
            to: library.games,
            searchText: query,
            favoritesOnly: favoritesOnly,
            category: selectedCategory == "All categories" ? nil : selectedCategory
        )
    }

    var body: some View {
        NavigationStack {
            Group {
                if library.libraryReadFailed {
                    libraryUnavailableState
                } else if library.games.isEmpty {
                    emptyState
                } else {
                    List {
                        Section {
                            Toggle("Favorites only", isOn: $favoritesOnly)
                            Picker("Category", selection: $selectedCategory) {
                                Text("All categories").tag("All categories")
                                ForEach(categories, id: \.self) { category in
                                    Text(category).tag(category)
                                }
                            }
                        }
                        Section {
                            if visible.isEmpty {
                                VStack(spacing: 10) {
                                    Image(systemName: "magnifyingglass")
                                        .font(.system(size: 30))
                                        .foregroundStyle(.secondary)
                                    Text("No matching games")
                                        .font(.headline)
                                    Text("Try a different search or clear the active filters.")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.center)
                                    Button("Clear search and filters") {
                                        query = ""
                                        favoritesOnly = false
                                        selectedCategory = "All categories"
                                    }
                                    .buttonStyle(.bordered)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 24)
                                .listRowSeparator(.hidden)
                            } else {
                                ForEach(visible) { game in
                            Button { open(game) } label: { row(game) }
                                .buttonStyle(.plain)
                                .swipeActions {
                                    Button {
                                        editingGame = game
                                    } label: {
                                        Label("Edit game details", systemImage: "pencil")
                                    }
                                    Button(role: .destructive) {
                                        deletingGame = game
                                    } label: {
                                        Label("Remove from library", systemImage: "trash")
                                    }
                                }
                                .contextMenu {
                                    Button {
                                        LayoutStore.reset(game.id)
                                    } label: {
                                        Label("Reset touch layout", systemImage: "arrow.counterclockwise")
                                    }
                                    Button {
                                        var updated = game
                                        updated.isFavorite.toggle()
                                        library.update(updated)
                                    } label: {
                                        Label(game.isFavorite ? "Remove favorite" : "Add to favorites",
                                              systemImage: game.isFavorite ? "star.slash" : "star")
                                    }
                                    Button(role: .destructive) {
                                        deletingGame = game
                                    } label: {
                                        Label("Remove from library", systemImage: "trash")
                                    }
                                }
                                }
                            }
                        } header: {
                            HStack {
                                Text("Games")
                                Spacer()
                                Text("\(visible.count) of \(library.games.count)")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("PortDeck")
            .searchable(text: $query, prompt: "Search games")
            .fileExporter(
                isPresented: $isExportingLibrary,
                document: exportDocument,
                contentType: .json,
                defaultFilename: "PortDeck-Library-Export"
            ) { result in
                if case .failure(let error) = result {
                    exportError = "The library export could not be saved: \(error.localizedDescription)"
                }
                exportDocument = nil
            }
            .alert("Library export issue", isPresented: Binding(
                get: { exportError != nil },
                set: { if !$0 { exportError = nil } }
            )) {
                Button("OK") { exportError = nil }
            } message: {
                Text(exportError ?? "")
            }
            .fileImporter(isPresented: $importingMadeira, allowedContentTypes: [.json]) { result in
                do {
                    let url = try result.get()
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    madeiraReview = try MadeiraDiscoveryImport.read(from: url)
                } catch {
                    madeiraImportError = error.localizedDescription
                }
            }
            .sheet(item: $madeiraReview) { snapshot in
                MadeiraDiscoveryReview(snapshot: snapshot, existing: library.games) { selected in
                    try library.importMadeira(snapshot, selection: selected)
                }
            }
            .alert("Madeira import issue", isPresented: Binding(
                get: { madeiraImportError != nil }, set: { if !$0 { madeiraImportError = nil } }
            )) {
                Button("OK") { madeiraImportError = nil }
            } message: { Text(madeiraImportError ?? "") }
            .confirmationDialog("Remove game from library?", isPresented: Binding(
                get: { deletingGame != nil }, set: { if !$0 { deletingGame = nil } }
            ), titleVisibility: .visible) {
                if let game = deletingGame {
                    Button("Remove from library", role: .destructive) {
                        library.remove(id: game.id)
                        deletingGame = nil
                    }
                }
                Button("Cancel", role: .cancel) { deletingGame = nil }
            } message: {
                if let game = deletingGame {
                    Text("Remove \(game.title)? This removes its PortDeck entry and touch layout, but does not delete game files or saves.")
                }
            }
            .confirmationDialog("Export library for Madeira?", isPresented: $showExportConfirmation, titleVisibility: .visible) {
                Button("Export") { exportLibrary() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Game names, tags, summaries, favorites and other descriptive fields are included as entered and may contain sensitive information. Artwork references, game files and runtime settings are not included.")
            }
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button { showManagement = true } label: { Image(systemName: "slider.horizontal.3") }
                        .accessibilityLabel("Game management")
                    Button { importingMadeira = true } label: { Image(systemName: "square.and.arrow.down") }
                        .accessibilityLabel("Import Madeira library snapshot")
                        .disabled(library.libraryReadFailed)
                    Button { showExportConfirmation = true } label: { Image(systemName: "square.and.arrow.up") }
                        .accessibilityLabel("Export library for Madeira")
                        .disabled(library.games.isEmpty)
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Add game")
                        .disabled(library.libraryReadFailed)
                }
            }
            .sheet(isPresented: $showAdd) { AddGameView() }
            .sheet(item: $editingGame) { game in
                GameMetadataEditor(game: game) { updated in library.update(updated) }
            }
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

    private func exportLibrary() {
        do {
            exportDocument = try MadeiraLibraryExportDocument(games: library.games)
            isExportingLibrary = true
        } catch {
            exportError = "The library export could not be prepared: \(error.localizedDescription)"
            Diagnostics.shared.record("library-export", exportError ?? "Export preparation failed.")
        }
    }

    private var libraryUnavailableState: some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 44)).foregroundColor(.orange)
            Text("Library unavailable").font(.headline)
            Text("The saved library could not be read. It has not been overwritten. Restore the library from a backup before making changes.")
                .font(.subheadline).foregroundColor(.secondary).multilineTextAlignment(.center)
            Text("A recovery copy was saved when possible.")
                .font(.footnote).foregroundColor(.secondary).multilineTextAlignment(.center)
        }
        .padding(32)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "gamecontroller")
                .font(.system(size: 44))
                .foregroundColor(.secondary)
            Text("No games yet").font(.headline)
            Text("Add a game folder or file and choose how you want to play it.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button { showAdd = true } label: {
                Label("Add a game", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(32)
    }

    private func open(_ game: GameEntry) {
        var g = game
        // A handoff request does not establish that Madeira actually launched a game.
        if g.runtimeID != "madeira" {
            g.lastPlayed = Date()
            library.update(g)
        }
        if RuntimeRegistry.descriptor(for: g.runtimeID)?.handoff != nil {
            handingOff = g
        } else {
            playing = g
        }
    }

    private func row(_ game: GameEntry) -> some View {
        let isHandoff = RuntimeRegistry.descriptor(for: game.runtimeID)?.handoff != nil
        return HStack(spacing: 12) {
            GameArtworkThumbnail(reference: game.artworkReference, title: game.title)
            VStack(alignment: .leading, spacing: 2) {
                Text(game.title).font(.headline)
                Text([RuntimeRegistry.descriptor(for: game.runtimeID)?.title ?? game.runtimeID,
                      game.category].compactMap { $0 }.joined(separator: " · "))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            if game.isFavorite {
                Image(systemName: "star.fill").foregroundColor(.yellow)
            }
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
    @State private var category = ""
    @State private var runtimeID = RuntimeRegistry.all[0].id
    @State private var libraryName = ""
    @State private var exeName = ""
    @State private var scheme = ""
    @State private var appName = ""
    @State private var bookmark: Data?
    @State private var pickedName: String?
    @State private var picking = false
    @State private var viewError: String?

    private var descriptor: RuntimeDescriptor? { RuntimeRegistry.descriptor(for: runtimeID) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Game") {
                    TextField("Title", text: $title)
                    TextField("Category (optional)", text: $category)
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
                do {
                    let url = try result.get()
                    let ok = url.startAccessingSecurityScopedResource()
                    defer { if ok { url.stopAccessingSecurityScopedResource() } }
                    let newBookmark = try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
                    bookmark = newBookmark
                    pickedName = url.lastPathComponent
                    if title.isEmpty { title = url.deletingPathExtension().lastPathComponent }
                } catch {
                    let nsError = error as NSError
                    if nsError.domain != NSCocoaErrorDomain || nsError.code != NSUserCancelledError {
                        viewError = "The selected item could not be saved: \(error.localizedDescription)"
                    }
                }
            }
            .alert("Could not add game", isPresented: Binding(
                get: { viewError != nil }, set: { if !$0 { viewError = nil } }
            )) { Button("OK") { viewError = nil } } message: { Text(viewError ?? "") }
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
            handoffAppName: h?.allowsCustomName == true && !appName.isEmpty ? appName : nil,
            category: category.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : category
        )
        if library.add(entry) {
            dismiss()
        } else {
            viewError = library.persistenceError ?? "The game could not be saved."
            library.clearPersistenceError()
        }
    }
}


/// Edits user-maintained library metadata without changing runtime or bookmark configuration.
struct GameMetadataEditor: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var library: LibraryStore
    let game: GameEntry
    let onSave: (GameEntry) -> Bool

    @State private var title: String
    @State private var category: String
    @State private var tags: String
    @State private var developer: String
    @State private var releaseYear: String
    @State private var artworkReference: String
    @State private var summary: String
    @State private var isFavorite: Bool
    @State private var saveError: String?

    init(game: GameEntry, onSave: @escaping (GameEntry) -> Bool) {
        self.game = game
        self.onSave = onSave
        _title = State(initialValue: game.title)
        _category = State(initialValue: game.category ?? "")
        _tags = State(initialValue: game.tags.joined(separator: ", "))
        _developer = State(initialValue: game.developer ?? "")
        _releaseYear = State(initialValue: game.releaseYear.map(String.init) ?? "")
        _artworkReference = State(initialValue: game.artworkReference ?? "")
        _summary = State(initialValue: game.summary ?? "")
        _isFavorite = State(initialValue: game.isFavorite)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Game") {
                    TextField("Title", text: $title)
                    TextField("Category", text: $category)
                    TextField("Developer / publisher", text: $developer)
                    TextField("Release year", text: $releaseYear)
                        .keyboardType(.numberPad)
                    Toggle("Favorite", isOn: $isFavorite)
                }
                Section("Organization") {
                    TextField("Tags, separated by commas", text: $tags, axis: .vertical)
                        .lineLimit(2...4)
                    TextField("Artwork reference (URL or local key)", text: $artworkReference)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section("Description") {
                    TextEditor(text: $summary)
                        .frame(minHeight: 100)
                }
            }
            .navigationTitle("Edit game details")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Could not save changes", isPresented: Binding(
                get: { saveError != nil }, set: { if !$0 { saveError = nil } }
            )) { Button("OK") { saveError = nil } } message: { Text(saveError ?? "") }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func save() {
        var updated = game
        updated.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.category = cleaned(category)
        updated.tags = Array(Set(tags.split(separator: ",").map {
            String($0).trimmingCharacters(in: .whitespacesAndNewlines)
        }.filter { !$0.isEmpty })).sorted()
        updated.developer = cleaned(developer)
        updated.releaseYear = Int(releaseYear.trimmingCharacters(in: .whitespacesAndNewlines))
        updated.artworkReference = cleaned(artworkReference)
        updated.summary = cleaned(summary)
        updated.isFavorite = isFavorite
        if onSave(updated) {
            dismiss()
        } else {
            saveError = library.persistenceError ?? "The changes could not be saved."
            library.clearPersistenceError()
        }
    }

    private func cleaned(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}


/// Displays remote artwork when a valid HTTP(S) reference is supplied.
/// Local cache keys and missing artwork intentionally use a neutral placeholder.
private struct GameArtworkThumbnail: View {
    let reference: String?
    let title: String

    private var remoteURL: URL? {
        guard let reference,
              let components = URLComponents(string: reference),
              let scheme = components.scheme?.lowercased(),
              scheme == "https" || scheme == "http",
              let url = components.url else { return nil }
        return url
    }

    var body: some View {
        Group {
            if let remoteURL {
                AsyncImage(url: remoteURL) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .empty, .failure:
                        placeholder
                    @unknown default:
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .frame(width: 54, height: 54)
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .accessibilityLabel("\(title) artwork")
    }

    private var placeholder: some View {
        RoundedRectangle(cornerRadius: 9, style: .continuous)
            .fill(Color.secondary.opacity(0.12))
            .overlay {
                Image(systemName: "gamecontroller.fill")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
    }
}
