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
            try values.encode(artworkReference, forKey: .artworkReference)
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
                artworkReference: game.artworkReference,
                developer: game.developer,
                releaseYear: game.releaseYear,
                summary: game.summary,
                isFavorite: game.isFavorite,
                addedAt: Self.iso8601(game.addedAt),
                lastPlayed: game.lastPlayed.map(Self.iso8601)
            )
        }
    }

    func encodedData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self)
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

/// Validated reader for Madeira's metadata-only discovery snapshot.
/// This stage produces review data only; it never mutates the PortDeck library.
struct MadeiraDiscoveryImport: Decodable, Equatable {
    struct Game: Decodable, Equatable {
        let id: UUID
        let portDeckID: UUID?
        let title: String
    }

    enum ImportError: Error, Equatable {
        case payloadTooLarge
        case unsupportedFormat
        case unsupportedVersion(Int)
        case emptyLibrary
        case tooManyGames
        case invalidTitle
        case duplicateMadeiraID
        case duplicatePortDeckID
    }

    static let expectedFormat = "app.madeira.library-snapshot"
    static let supportedVersion = 1
    static let maximumBytes = 10 * 1024 * 1024
    static let maximumGames = 1_000
    static let maximumTitleLength = 500

    let games: [Game]

    private struct Envelope: Decodable {
        let format: String
        let formatVersion: Int
        let games: [Game]
    }

    private init(games: [Game]) {
        self.games = games
    }

    static func decode(_ data: Data) throws -> MadeiraDiscoveryImport {
        guard data.count <= maximumBytes else { throw ImportError.payloadTooLarge }
        let envelope = try JSONDecoder().decode(Envelope.self, from: data)
        guard envelope.format == expectedFormat else { throw ImportError.unsupportedFormat }
        guard envelope.formatVersion == supportedVersion else {
            throw ImportError.unsupportedVersion(envelope.formatVersion)
        }
        guard !envelope.games.isEmpty else { throw ImportError.emptyLibrary }
        guard envelope.games.count <= maximumGames else { throw ImportError.tooManyGames }

        var madeiraIDs = Set<UUID>()
        var portDeckIDs = Set<UUID>()
        for game in envelope.games {
            let title = game.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty, title.count <= maximumTitleLength else {
                throw ImportError.invalidTitle
            }
            guard madeiraIDs.insert(game.id).inserted else {
                throw ImportError.duplicateMadeiraID
            }
            if let portDeckID = game.portDeckID, !portDeckIDs.insert(portDeckID).inserted {
                throw ImportError.duplicatePortDeckID
            }
        }
        return MadeiraDiscoveryImport(games: envelope.games)
    }
}
