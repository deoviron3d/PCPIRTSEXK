import Foundation

func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() { fatalError(message) }
}
let id = "1DA4BC29-1F4A-4B12-A8D7-A2B4915FBB40"
let game: [String: Any] = [
    "portDeckID": id, "title": "Game", "tags": ["story"],
    "isFavorite": false, "addedAt": "2026-12-12T00:00:00.000Z"
]
func payload(_ games: [[String: Any]], version: Int = 1, format: String = "com.portdeck.library-export", date: String = "2026-12-12T00:00:00Z") -> Data {
    try! JSONSerialization.data(withJSONObject: ["format": format, "formatVersion": version, "createdAt": date, "games": games])
}
func rejects(_ data: Data, _ expected: PortDeckLibraryImportError) {
    do { _ = try PortDeckLibraryImport.decode(data); fatalError("accepted invalid payload") }
    catch let error as PortDeckLibraryImportError { require(error == expected, "wrong import error") }
    catch { fatalError("unexpected decoding error: \(error)") }
}
let decoded = try PortDeckLibraryImport.decode(payload([game]))
require(decoded.games.count == 1 && decoded.games[0].portDeckID == UUID(uuidString: id), "valid payload")
rejects(payload([game], version: 2), .unsupportedVersion)
rejects(payload([game], format: "other"), .unsupportedFormat)
rejects(payload([]), .emptyLibrary)
rejects(payload([game, game]), .duplicateIdentity)
rejects(payload([game], date: "not-a-date"), .invalidGame)
var badDate = game
badDate["addedAt"] = "2026-12-12"
rejects(payload([badDate]), .invalidGame)
var blankTitle = game
blankTitle["title"] = " \n "
rejects(payload([blankTitle]), .invalidGame)
rejects(Data(repeating: 0, count: 10 * 1024 * 1024 + 1), .payloadTooLarge)
// Exercise the actual file reader, including multiple chunks and the exact size boundary.
let temporaryDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: temporaryDirectory) }
let file = temporaryDirectory.appendingPathComponent("import.json")
var atLimit = payload([game])
atLimit.append(Data(repeating: 0x20, count: PortDeckLibraryImport.maxPayloadBytes - atLimit.count))
try atLimit.write(to: file)
let fromFile = try PortDeckLibraryImport.read(from: file)
require(fromFile.games.count == 1 && fromFile.games[0].portDeckID == UUID(uuidString: id), "valid file at limit")
atLimit.append(0x20)
try atLimit.write(to: file)
do {
    _ = try PortDeckLibraryImport.read(from: file)
    fatalError("accepted an oversized file")
} catch PortDeckLibraryImportError.payloadTooLarge {
    // Expected: the size cap applies to bytes read, not file-provider metadata.
}
try Data().write(to: file)
do {
    _ = try PortDeckLibraryImport.read(from: file)
    fatalError("accepted an empty file")
} catch is DecodingError {
    // Malformed JSON must never produce a reviewable import.
}
print("PortDeck Madeira library import contract passed")
