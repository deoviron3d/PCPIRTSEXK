import Foundation

let m1 = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
let m2 = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
let p1 = UUID(uuidString: "00000000-0000-0000-0000-000000000003")!
let first = PortDeckDiscoverySnapshot.Game(id: m1, portDeckID: p1, title: "Game")
let second = PortDeckDiscoverySnapshot.Game(id: m2, portDeckID: nil, title: "Other")
let snapshot = try PortDeckDiscoverySnapshot(games: [second, first])
let object = try JSONSerialization.jsonObject(with: snapshot.encodedData()) as! [String: Any]
precondition(object["format"] as? String == "app.madeira.library-snapshot")
precondition(object["formatVersion"] as? Int == 1)
let games = object["games"] as! [[String: Any]]
precondition(games.count == 2 && games[0]["id"] as? String == m1.uuidString)
precondition(Set(games[0].keys) == Set(["id", "portDeckID", "title"]))
precondition(games[0]["portDeckID"] as? String == p1.uuidString)
precondition(games[1]["portDeckID"] == nil)
func rejects(_ games: [PortDeckDiscoverySnapshot.Game]) {
    do { _ = try PortDeckDiscoverySnapshot(games: games); fatalError("accepted invalid games") }
    catch {}
}
rejects([])
rejects([first, first])
rejects([first, .init(id: m2, portDeckID: p1, title: "Conflicting")])
rejects([.init(id: m1, portDeckID: nil, title: "  ")])
print("Madeira discovery export contract passed")
