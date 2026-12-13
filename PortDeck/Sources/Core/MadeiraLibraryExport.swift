import Foundation
import SwiftUI
import UniformTypeIdentifiers

/// Portable metadata-only export. Runtime configuration and security-scoped bookmarks
/// deliberately stay inside PortDeck and are never included in the Madeira handoff.
struct MadeiraLibraryExport: Codable, Equatable {
    let format: String
    let formatVersion: Int
    let createdAt: String
    let games: [Game]

    struct Game: Codable, Equatable {
        let portDeckID: UUID
        let title: String
        let category: String?
        let tags: [String]
        let artworkReference: String?
        let developer: String?
        let releaseYear: Int?
        let summary: String?
        let isFavorite: Bool
        let addedAt: String
        let lastPlayed: String?

        private enum CodingKeys: String, CodingKey {
            case portDeckID, title, category, tags, artworkReference
            case developer, releaseYear, summary, isFavorite, addedAt, lastPlayed
        }

        func encode(to encoder: Encoder) throws {
            var values = encoder.container(keyedBy: CodingKeys.self)
            try values.encode(portDeckID, forKey: .portDeckID)
            try values.encode(title, forKey: .title)
            try values.encode(category, forKey: .category)
            try values.encode(tags, forKey: .tags)
            // Keep the version-1 key for compatibility, but never serialize references.
            try values.encodeNil(forKey: .artworkReference)
            try values.encode(developer, forKey: .developer)
            try values.encode(releaseYear, forKey: .releaseYear)
            try values.encode(summary, forKey: .summary)
            try values.encode(isFavorite, forKey: .isFavorite)
            try values.encode(addedAt, forKey: .addedAt)
            try values.encode(lastPlayed, forKey: .lastPlayed)
        }
    }

    init(games: [GameEntry], createdAt: Date = Date()) {
        format = "com.portdeck.library-export"
        formatVersion = 1
        self.createdAt = Self.iso8601(createdAt)
        self.games = games.sorted { $0.id.uuidString < $1.id.uuidString }.map { game in
            Game(
                portDeckID: game.id,
                title: game.title,
                category: game.category,
                tags: game.tags,
                // Artwork references may contain private paths, credentials or signed URLs.
                // They are not portable between app containers, so never export them.
                artworkReference: nil,
                developer: game.developer,
                releaseYear: game.releaseYear,
                summary: game.summary,
                isFavorite: game.isFavorite,
                addedAt: Self.iso8601(game.addedAt),
                lastPlayed: game.lastPlayed.map(Self.iso8601)
            )
        }
    }

    enum ExportError: LocalizedError, Equatable {
        case emptyLibrary, tooManyGames, duplicateIdentity, invalidMetadata, payloadTooLarge

        var errorDescription: String? {
            switch self {
            case .emptyLibrary: return "There are no games to export."
            case .tooManyGames: return "Madeira accepts at most 1,000 games in one import."
            case .duplicateIdentity: return "The library contains duplicate game identities; no export was created."
            case .invalidMetadata: return "A game's title or metadata exceeds Madeira's import limits."
            case .payloadTooLarge: return "The library export exceeds Madeira's 10 MB import limit."
            }
        }
    }

    /// Reject files that the pinned Madeira importer would reject, before presenting the exporter.
    func encodedData() throws -> Data {
        guard !games.isEmpty else { throw ExportError.emptyLibrary }
        guard games.count <= 1_000 else { throw ExportError.tooManyGames }
        var identities = Set<UUID>()
        for game in games {
            guard identities.insert(game.portDeckID).inserted else { throw ExportError.duplicateIdentity }
            let title = game.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty, title.count <= 500,
                  game.tags.count <= 100, game.tags.allSatisfy({ $0.count <= 100 }),
                  (game.category?.count ?? 0) <= 256,
                  (game.developer?.count ?? 0) <= 256,
                  (game.summary?.count ?? 0) <= 10_000 else { throw ExportError.invalidMetadata }
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(self)
        guard data.count <= 10 * 1024 * 1024 else { throw ExportError.payloadTooLarge }
        return data
    }

    private static func iso8601(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }
}

/// FileExporter document for the user-mediated PortDeck → Madeira library handoff.
struct MadeiraLibraryExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data

    init(games: [GameEntry]) throws {
        data = try MadeiraLibraryExport(games: games).encodedData()
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

/// A user-mediated, metadata-only snapshot. Madeira owns the executable and profile.
struct MadeiraDiscoveryImport: Decodable, Identifiable {
    var id: UUID { reviewID }
    private let reviewID = UUID()
    let format: String
    let formatVersion: Int
    let games: [Game]

    struct Game: Decodable, Identifiable {
        let id: UUID
        let portDeckID: UUID?
        let title: String
    }

    private enum CodingKeys: String, CodingKey { case format, formatVersion, games }
    static let maximumBytes = 5 * 1024 * 1024

    enum ImportError: LocalizedError {
        case tooLarge, unsupported, empty, invalid, conflict, duplicateLocalIdentity, noSelection, libraryUnavailable
        var errorDescription: String? {
            switch self {
            case .tooLarge: return "The Madeira snapshot exceeds the 5 MB limit."
            case .unsupported: return "This is not a supported Madeira library snapshot."
            case .empty: return "The snapshot contains no games."
            case .invalid: return "The snapshot contains invalid or duplicate game identities."
            case .conflict: return "An identity conflicts with an existing PortDeck game. No changes were saved."
            case .duplicateLocalIdentity: return "The PortDeck library contains duplicate game identities. No changes were saved; restore a valid library before importing."
            case .noSelection: return "Select at least one game to import."
            case .libraryUnavailable: return "The existing library could not be read. Restore it before importing."
            }
        }
    }

    static func read(from url: URL) throws -> MadeiraDiscoveryImport {
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        var data = Data()
        while data.count <= maximumBytes {
            let chunk = try file.read(upToCount: min(65_536, maximumBytes + 1 - data.count)) ?? Data()
            if chunk.isEmpty { break }
            data.append(chunk)
        }
        return try decode(data)
    }

    static func decode(_ data: Data) throws -> MadeiraDiscoveryImport {
        guard data.count <= maximumBytes else { throw ImportError.tooLarge }
        let result = try JSONDecoder().decode(Self.self, from: data)
        guard result.format == "app.madeira.library-snapshot", result.formatVersion == 1 else { throw ImportError.unsupported }
        guard !result.games.isEmpty else { throw ImportError.empty }
        guard result.games.count <= 1_000 else { throw ImportError.invalid }
        var madeiraIDs = Set<UUID>()
        var portDeckIDs = Set<UUID>()
        for game in result.games {
            let title = game.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty, title.count <= 500, madeiraIDs.insert(game.id).inserted else { throw ImportError.invalid }
            if let id = game.portDeckID, !portDeckIDs.insert(id).inserted { throw ImportError.invalid }
        }
        return result
    }

    /// Prepare all changes before writing. Existing descriptive metadata and settings are never overwritten.
    func applying(selection: Set<UUID>, to existing: [GameEntry]) throws -> [GameEntry] {
        guard !selection.isEmpty, selection.isSubset(of: Set(games.map(\.id))) else { throw ImportError.noSelection }
        // An ambiguous existing library cannot safely receive associations, even
        // when the selected snapshot omits a claimed PortDeck ID.
        var portDeckIDs = Set<UUID>()
        var madeiraIDs = Set<UUID>()
        for entry in existing {
            guard portDeckIDs.insert(entry.id).inserted else { throw ImportError.duplicateLocalIdentity }
            if let id = entry.madeiraID, !madeiraIDs.insert(id).inserted { throw ImportError.duplicateLocalIdentity }
        }
        var next = existing
        for game in games where selection.contains(game.id) {
            let byMadeira = next.indices.filter { next[$0].madeiraID == game.id }
            let byPortDeck = game.portDeckID.map { id in next.indices.filter { next[$0].id == id } } ?? []
            guard byMadeira.count <= 1, byPortDeck.count <= 1 else { throw ImportError.conflict }
            if let m = byMadeira.first {
                guard next[m].runtimeID == "madeira",
                      game.portDeckID == nil || game.portDeckID == next[m].id else { throw ImportError.conflict }
                continue
            }
            if let p = byPortDeck.first {
                guard next[p].runtimeID == "madeira", next[p].madeiraID == nil else { throw ImportError.conflict }
                next[p].madeiraID = game.id
            } else {
                let id = game.portDeckID ?? UUID()
                guard !next.contains(where: { $0.id == id }) else { throw ImportError.conflict }
                next.append(GameEntry(id: id, title: game.title.trimmingCharacters(in: .whitespacesAndNewlines),
                                      runtimeID: "madeira", madeiraID: game.id))
            }
        }
        return next
    }
}

struct MadeiraDiscoveryReview: View {
    let snapshot: MadeiraDiscoveryImport
    let existing: [GameEntry]
    let apply: (Set<UUID>) throws -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<UUID> = []
    @State private var error: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Select the Madeira games to add or associate. Existing PortDeck details are preserved. No game files or settings are transferred.")
                    Text("For games not already associated in Madeira, export your PortDeck library afterward and confirm the association in Madeira before requesting a launch.")
                        .font(.footnote).foregroundColor(.secondary)
                }
                ForEach(snapshot.games) { game in
                    Toggle(isOn: Binding(
                        get: { selected.contains(game.id) },
                        set: { if $0 { selected.insert(game.id) } else { selected.remove(game.id) } }
                    )) {
                        VStack(alignment: .leading) {
                            Text(game.title)
                            Text("Madeira ID: \(game.id.uuidString)")
                                .font(.caption2).foregroundColor(.secondary).textSelection(.enabled)
                            if let portDeckID = game.portDeckID {
                                Text("Claimed PortDeck ID: \(portDeckID.uuidString)")
                                    .font(.caption2).foregroundColor(.secondary).textSelection(.enabled)
                                if let match = existing.first(where: { $0.id == portDeckID }) {
                                    Text("Existing PortDeck game: \(match.title) (\(match.runtimeID))")
                                        .font(.caption).foregroundColor(.secondary)
                                } else {
                                    Text("No existing game with this PortDeck ID")
                                        .font(.caption).foregroundColor(.secondary)
                                }
                            } else if let match = existing.first(where: { $0.madeiraID == game.id }) {
                                Text("Existing PortDeck game: \(match.title)")
                                    .font(.caption).foregroundColor(.secondary)
                            } else {
                                Text("Not yet associated in Madeira")
                                    .font(.caption).foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Review Madeira games")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import") {
                        do { try apply(selected); dismiss() }
                        catch { self.error = error.localizedDescription }
                    }.disabled(selected.isEmpty)
                }
            }
            .alert("Import failed", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") { error = nil }
            } message: { Text(error ?? "") }
        }
    }
}
