import Foundation

// Minimal substitute for the fields used by the actual discovery planner.
struct GameEntry: Equatable {
    let id: UUID
    var title: String
    var runtimeID: String
    var madeiraID: UUID?
    var preservedMetadata: String = "local settings"
}

let madeiraID = UUID(), otherID = UUID(), portDeckID = UUID()
func payload(_ games: [[String: Any]], version: Int = 1) throws -> Data {
    try JSONSerialization.data(withJSONObject: ["format": "app.madeira.library-snapshot", "formatVersion": version, "games": games])
}
let first: [String: Any] = ["id": madeiraID.uuidString, "portDeckID": portDeckID.uuidString, "title": "Madeira title"]
let second: [String: Any] = ["id": otherID.uuidString, "title": "Other"]
let snapshot = try MadeiraDiscoveryImport.decode(payload([first, second]))
let existing = GameEntry(id: portDeckID, title: "My title", runtimeID: "madeira", madeiraID: nil)
let associated = try snapshot.applying(selection: [madeiraID], to: [existing])
precondition(associated.count == 1 && associated[0].madeiraID == madeiraID)
precondition(associated[0].title == "My title" && associated[0].preservedMetadata == "local settings")
let associatedAgain = try snapshot.applying(selection: [madeiraID], to: associated)
precondition(associatedAgain == associated)
let added = try snapshot.applying(selection: [otherID], to: associated)
precondition(added.count == 2 && added[1].madeiraID == otherID && added[1].title == "Other")
let addedAgain = try snapshot.applying(selection: [otherID], to: added)
precondition(addedAgain == added)
func reject(_ action: () throws -> Void) {
    do { try action(); fatalError("Expected rejection") } catch {}
}
reject { _ = try snapshot.applying(selection: [], to: [existing]) }
reject { _ = try snapshot.applying(selection: [madeiraID], to: [GameEntry(id: portDeckID, title: "Other", runtimeID: "demo", madeiraID: nil)]) }
reject { _ = try snapshot.applying(selection: [madeiraID], to: [GameEntry(id: portDeckID, title: "Other", runtimeID: "madeira", madeiraID: UUID())]) }
// Reject ambiguity anywhere in the local library, even when the selected
// snapshot has no PortDeck claim or the duplicate concerns another game.
let existingMadeira = GameEntry(id: portDeckID, title: "Madeira", runtimeID: "madeira", madeiraID: otherID)
let duplicatePortDeck = GameEntry(id: portDeckID, title: "Duplicate", runtimeID: "demo", madeiraID: nil)
let duplicateMadeira = GameEntry(id: UUID(), title: "Duplicate Madeira", runtimeID: "madeira", madeiraID: otherID)
func rejectsLocalDuplicates(_ entries: [GameEntry], selection: Set<UUID>) {
    do {
        _ = try snapshot.applying(selection: selection, to: entries)
        fatalError("accepted ambiguous local identity")
    } catch MadeiraDiscoveryImport.ImportError.duplicateLocalIdentity {
        // Expected; applying is pure and the caller's library remains unchanged.
    } catch { fatalError("unexpected error: \(error)") }
}
rejectsLocalDuplicates([existingMadeira, duplicatePortDeck], selection: [otherID])
rejectsLocalDuplicates([existingMadeira, duplicateMadeira], selection: [madeiraID])
reject { _ = try MadeiraDiscoveryImport.decode(payload([first, first])) }
reject { _ = try MadeiraDiscoveryImport.decode(payload([first], version: 2)) }
reject { _ = try MadeiraDiscoveryImport.decode(Data(repeating: 0, count: MadeiraDiscoveryImport.maximumBytes + 1)) }
let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: dir) }
let file = dir.appendingPathComponent("snapshot.json")
var atLimit = try payload([first])
atLimit.append(Data(repeating: 0x20, count: MadeiraDiscoveryImport.maximumBytes - atLimit.count))
try atLimit.write(to: file)
let readAtLimit = try MadeiraDiscoveryImport.read(from: file)
precondition(readAtLimit.games.count == 1)
atLimit.append(0x20)
try atLimit.write(to: file)
reject { _ = try MadeiraDiscoveryImport.read(from: file) }
print("PortDeck Madeira discovery import contract passed")
