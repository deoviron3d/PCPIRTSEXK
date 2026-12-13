import SwiftUI

final class LibraryStore: ObservableObject {
    @Published private(set) var games: [GameEntry] = []
    @Published private(set) var persistenceError: String?
    private let fileURL: URL
    private(set) var libraryReadFailed = false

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

    /// Publish a mutation only after the entire new library has been saved.
    @discardableResult
    func add(_ game: GameEntry) -> Bool {
        guard canModifyLibrary() else { return false }
        guard !games.contains(where: { $0.id == game.id }) else {
            return reportFailure("A game with this identity already exists in the library.")
        }
        var next = games
        next.append(game)
        return persist(next)
    }

    @discardableResult
    func update(_ game: GameEntry) -> Bool {
        guard canModifyLibrary() else { return false }
        guard let index = games.firstIndex(where: { $0.id == game.id }) else {
            return reportFailure("This game is no longer in the library.")
        }
        var next = games
        next[index] = game
        return persist(next)
    }

    @discardableResult
    func remove(id: UUID) -> Bool {
        guard canModifyLibrary() else { return false }
        guard games.contains(where: { $0.id == id }) else {
            return reportFailure("This game is no longer in the library.")
        }
        guard persist(games.filter { $0.id != id }) else { return false }
        UserDefaults.standard.removeObject(forKey: "touchLayout." + id.uuidString)
        return true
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

    private func canModifyLibrary() -> Bool {
        guard !libraryReadFailed else {
            return reportFailure("The saved library could not be read. It has not been overwritten; restore it before making changes.")
        }
        return true
    }

    @discardableResult
    private func reportFailure(_ message: String) -> Bool {
        persistenceError = message
        Diagnostics.shared.record("library", message)
        return false
    }

    private func persist(_ next: [GameEntry]) -> Bool {
        do {
            let data = try JSONEncoder().encode(next)
            try data.write(to: fileURL, options: .atomic)
            games = next
            persistenceError = nil
            return true
        } catch {
            return reportFailure("The library could not be saved: \(error.localizedDescription)")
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
