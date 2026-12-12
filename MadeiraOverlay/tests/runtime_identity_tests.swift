import Foundation

@main
struct RuntimeIdentityTests {
    @MainActor static func main() {
        let revision = "fbad430410b4075192166172447c859714726de9"
        let full = PortDeckMadeiraRuntimeManager.snapshot(
            info: ["CFBundleDisplayName": " Madeira ", "CFBundleShortVersionString": " 1.2 ", "CFBundleVersion": " 42 "],
            bundleIdentifier: " app.example.madeira "
        )
        precondition(full.status == .hostAvailable)
        precondition(full.displayName == "Madeira" && full.bundleIdentifier == "app.example.madeira")
        precondition(full.marketingVersion == "1.2" && full.buildNumber == "42" && full.sourceRevision == revision)
        let missing = PortDeckMadeiraRuntimeManager.snapshot(
            info: ["CFBundleDisplayName": "  ", "CFBundleName": "Fallback", "CFBundleShortVersionString": "", "CFBundleVersion": 42],
            bundleIdentifier: " \n "
        )
        precondition(missing.status == .versionMetadataIncomplete)
        precondition(missing.displayName == "Fallback" && missing.bundleIdentifier == nil)
        precondition(missing.marketingVersion == nil && missing.buildNumber == nil && missing.sourceRevision == revision)
        print("Madeira runtime identity contract passed")
    }
}
