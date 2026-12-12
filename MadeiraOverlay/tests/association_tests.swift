import Foundation

struct LibraryEntry {
    let id: UUID
    var portDeckID: UUID?
    var portDeckMetadata: PortDeckImportedMetadata?
}

@MainActor
final class LibraryModel {
    var entries: [LibraryEntry] = []
    var shouldFail = false
    var writes = 0
    func persist(_ next: [LibraryEntry], wait: Bool) -> Bool {
        precondition(wait)
        writes += 1
        if shouldFail { return false }
        entries = next
        return true
    }
}

@main
struct AssociationTests {
    @MainActor static func main() {
        let p1 = UUID(), p2 = UUID(), m1 = UUID(), m2 = UUID()
        let metadata = PortDeckImportedMetadata(title: "A", category: nil, tags: [], artworkReference: nil, developer: nil, releaseYear: nil, summary: nil, isFavorite: false, addedAt: "2026-12-12T00:00:00Z", lastPlayed: nil)
        let model = LibraryModel()
        model.entries = [LibraryEntry(id: m1, portDeckID: nil, portDeckMetadata: nil), LibraryEntry(id: m2, portDeckID: nil, portDeckMetadata: nil)]
        func pair(_ p: UUID, _ m: UUID) -> (portDeckID: UUID, madeiraEntryID: UUID, metadata: PortDeckImportedMetadata) { (p, m, metadata) }
        precondition(model.associatePortDeckGames([]) == .invalidSelection)
        precondition(model.associatePortDeckGames([pair(p1, m1), pair(p1, m2)]) == .duplicatePortDeckIdentity)
        precondition(model.associatePortDeckGames([pair(p1, m1), pair(p2, m1)]) == .duplicateMadeiraEntry)
        precondition(model.associatePortDeckGames([pair(p1, m1), pair(p2, UUID())]) == .entryNotFound)
        precondition(model.entries[0].portDeckID == nil && model.writes == 0)
        model.shouldFail = true
        precondition(model.associatePortDeckGames([pair(p1, m1)]) == .persistenceFailed)
        precondition(model.entries[0].portDeckID == nil)
        model.shouldFail = false
        precondition(model.associatePortDeckGames([pair(p1, m1), pair(p2, m2)]) == .associated)
        precondition(model.entries[0].portDeckID == p1 && model.entries[1].portDeckID == p2)
        precondition(model.entries[0].portDeckMetadata == metadata)
        let writes = model.writes
        precondition(model.associatePortDeckGames([pair(p1, m1), pair(p2, m2)]) == .alreadyAssociated)
        precondition(model.writes == writes)
        precondition(model.associatePortDeckGames([pair(p1, m2)]) == .portDeckIdentityAlreadyUsed)
        precondition(model.associatePortDeckGames([pair(UUID(), m1)]) == .madeiraEntryAlreadyMapped)
        print("PortDeck Madeira association contract passed")
    }
}
