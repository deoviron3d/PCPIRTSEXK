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
