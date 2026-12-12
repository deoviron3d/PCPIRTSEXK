import SwiftUI

final class LibraryStore: ObservableObject {
    @Published private(set) var games: [GameEntry] = []
    @Published private(set) var persistenceError: String?
    private let fileURL: URL
    private var libraryReadFailed = false

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("library.json")
        load()
    }

    /// Injectable location for focused persistence tests.
    init(fileURL: URL) {
        self.fileURL = fileURL
        load()
    }

    func add(_ game: GameEntry) {
        guard !games.contains(where: { $0.id == game.id }) else { return }
        games.append(game)
        save()
    }

    func update(_ game: GameEntry) {
        guard let i = games.firstIndex(where: { $0.id == game.id }) else { return }
        games[i] = game
        save()
    }

    func remove(id: UUID) {
        games.removeAll { $0.id == id }
        UserDefaults.standard.removeObject(forKey: "touchLayout." + id.uuidString)
        save()
    }

    /// Import is atomic: publish the new library only after its complete snapshot is saved.
    func importMadeira(_ snapshot: MadeiraDiscoveryImport, selection: Set<UUID>) throws {
        guard !libraryReadFailed else { throw MadeiraDiscoveryImport.ImportError.libraryUnavailable }
        let next = try snapshot.applying(selection: selection, to: games)
        let data = try JSONEncoder().encode(next)
        try data.write(to: fileURL, options: .atomic)
        games = next
        persistenceError = nil
    }

    func clearPersistenceError() { persistenceError = nil }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            games = try JSONDecoder().decode([GameEntry].self, from: data)
        } catch {
            libraryReadFailed = true
            let recoveryURL = fileURL.appendingPathExtension("corrupt-\(Int(Date().timeIntervalSince1970))")
            try? FileManager.default.copyItem(at: fileURL, to: recoveryURL)
            persistenceError = "The saved library could not be read. A recovery copy was preserved when possible: \(error.localizedDescription)"
            Diagnostics.shared.record("library", persistenceError ?? "Library load failed.")
        }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(games)
            try data.write(to: fileURL, options: .atomic)
            persistenceError = nil
        } catch {
            persistenceError = "The library could not be saved: \(error.localizedDescription)"
            Diagnostics.shared.record("library", persistenceError ?? "Library save failed.")
        }
    }
}

enum LayoutStore {
    private static func key(_ id: UUID) -> String { "touchLayout." + id.uuidString }

    static func load(_ id: UUID) -> TouchLayout? {
        guard let data = UserDefaults.standard.data(forKey: key(id)) else { return nil }
        return try? JSONDecoder().decode(TouchLayout.self, from: data)
    }

    static func reset(_ id: UUID) {
        UserDefaults.standard.removeObject(forKey: key(id))
    }

    static func save(_ layout: TouchLayout, for id: UUID) {
        if let data = try? JSONEncoder().encode(layout) {
            UserDefaults.standard.set(data, forKey: key(id))
        }
    }
}
