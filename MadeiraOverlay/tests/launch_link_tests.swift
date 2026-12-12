import Foundation

func expect(_ value: Bool, _ message: String) {
    if !value { fatalError(message) }
}

let id = UUID(uuidString: "1DA4BC29-1F4A-4B12-A8D7-A2B4915FBB40")!
func parse(_ text: String) -> UUID? {
    guard let url = URL(string: text) else { return nil }
    return PortDeckLaunchLink.gameID(url)
}
expect(parse("madeira://portdeck/play?id=\(id.uuidString)") == id, "valid link")
expect(parse("MADEIRA://PORTDECK/play?id=\(id.uuidString.lowercased())") == id, "case-insensitive UUID and host")
for invalid in [
    "madeira://portdeck/play",
    "madeira://portdeck/play?id=invalid",
    "madeira://portdeck/play?id=\(id.uuidString)&id=\(id.uuidString)",
    "madeira://portdeck/play?id=\(id.uuidString)&exe=evil.exe",
    "madeira://portdeck/play?id=\(id.uuidString)#fragment",
    "madeira://portdeck:42/play?id=\(id.uuidString)",
    "madeira://user@portdeck/play?id=\(id.uuidString)",
    "madeira://other/play?id=\(id.uuidString)",
    "https://portdeck/play?id=\(id.uuidString)",
    "madeira://portdeck/other?id=\(id.uuidString)"
] {
    expect(parse(invalid) == nil, "rejected: \(invalid)")
}
print("PortDeck Madeira launch-link contract passed")
