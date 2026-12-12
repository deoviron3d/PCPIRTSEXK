import Foundation

// Minimal model for compiling PortDeck's unchanged Foundation-only export contract.
struct GameEntry {
    let id: UUID
    let title: String
    let category: String?
    let tags: [String]
    let artworkReference: String?
    let developer: String?
    let releaseYear: Int?
    let summary: String?
    let isFavorite: Bool
    let addedAt: Date
    let lastPlayed: Date?
}

func makeGame(id: UUID = UUID(), title: String = "Game", tags: [String] = [], artwork: String? = nil, summary: String? = nil) -> GameEntry {
    GameEntry(id: id, title: title, category: nil, tags: tags, artworkReference: artwork,
              developer: nil, releaseYear: nil, summary: summary, isFavorite: false,
              addedAt: Date(timeIntervalSince1970: 0), lastPlayed: nil)
}

func expectError(_ games: [GameEntry], _ expected: MadeiraLibraryExport.ExportError) {
    do {
        _ = try MadeiraLibraryExport(games: games).encodedData()
        fatalError("Accepted an invalid export")
    } catch let error as MadeiraLibraryExport.ExportError {
        precondition(error == expected)
    } catch {
        fatalError("Unexpected export error: \(error)")
    }
}

let id = UUID()
let original = makeGame(id: id, artwork: "https://user:password@example.com/private?token=secret")
let bytes = try MadeiraLibraryExport(games: [original], createdAt: Date(timeIntervalSince1970: 0)).encodedData()
let imported = try PortDeckLibraryImport.decode(bytes)
precondition(imported.games.count == 1 && imported.games[0].portDeckID == id)
precondition(imported.games[0].artworkReference == nil)
precondition(!String(decoding: bytes, as: UTF8.self).contains("password"))
precondition(original.artworkReference != nil)
expectError([], .emptyLibrary)
expectError([original, original], .duplicateIdentity)
expectError((0...1_000).map { _ in makeGame() }, .tooManyGames)
expectError([makeGame(title: "  ")], .invalidMetadata)
expectError([makeGame(tags: (0...100).map { "tag\($0)" })], .invalidMetadata)
expectError([makeGame(summary: String(repeating: "x", count: 10_001))], .invalidMetadata)
let multiByteSummary = String(repeating: "😀", count: 10_000)
expectError((0..<270).map { _ in makeGame(summary: multiByteSummary) }, .payloadTooLarge)
print("PortDeck export and Madeira import contract passed")
