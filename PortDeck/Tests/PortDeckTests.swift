import XCTest
import Foundation
@testable import PortDeck

final class PortDeckTests: XCTestCase {
    func testGameSettingsDecodeUsesSafeDefaults() throws {
        let settings = try JSONDecoder().decode(GameSettings.self, from: Data("{}".utf8))
        XCTAssertEqual(settings.displayMode, .fit)
        XCTAssertEqual(settings.aspect, .screen)
        XCTAssertEqual(settings.resolutionScale, 1.0)
        XCTAssertTrue(settings.showHUD)
        XCTAssertEqual(settings.adsMode, .hold)
    }



    func testGameSettingsClampOutOfRangePersistedValues() throws {
        let data = Data("{\"resolutionScale\":5,\"touchOpacity\":0,\"lookSensitivity\":10}".utf8)
        let settings = try JSONDecoder().decode(GameSettings.self, from: data)
        XCTAssertEqual(settings.resolutionScale, 1.0)
        XCTAssertEqual(settings.touchOpacity, 0.2)
        XCTAssertEqual(settings.lookSensitivity, 3.0)
    }

    func testGameEntryDecodesOlderLibraryRecordsWithDefaults() throws {
        let legacy = Data("{\"title\":\"Legacy title\",\"runtimeID\":\"demo\"}".utf8)
        let entry = try JSONDecoder().decode(GameEntry.self, from: legacy)
        XCTAssertEqual(entry.title, "Legacy title")
        XCTAssertEqual(entry.runtimeID, "demo")
        XCTAssertNil(entry.bookmark)
        XCTAssertEqual(entry.settings, GameSettings())
        let incomplete = try JSONDecoder().decode(GameEntry.self, from: Data("{\"title\":\"Missing runtime\"}".utf8))
        XCTAssertEqual(incomplete.runtimeID, "unconfigured")
    }

    func testCompatibilityRecordDecodesLegacyEvidenceWithoutEnvironmentFields() throws {
        let id = UUID()
        let json = """
        {"gameID":"\(id.uuidString)","status":"playable","notes":"Observed launch","runtimeVersion":"FEX 1.0"}
        """
        let record = try JSONDecoder().decode(CompatibilityRecord.self, from: Data(json.utf8))
        XCTAssertEqual(record.gameID, id)
        XCTAssertEqual(record.status, .playable)
        XCTAssertNil(record.gameBuild)
        XCTAssertNil(record.deviceModel)
        XCTAssertNil(record.osVersion)
        XCTAssertNil(record.graphicsBackend)
        XCTAssertNil(record.settingsSummary)
    }

    func testDecodedLibraryMetadataIsNormalized() throws {
        let json = """
        {"title":"Metadata Game","runtimeID":"madeira","category":"  RPG  ","tags":[" story ","","action","story"]}
        """
        let game = try JSONDecoder().decode(GameEntry.self, from: Data(json.utf8))
        XCTAssertEqual(game.category, "RPG")
        XCTAssertEqual(game.tags, ["action", "story"])
    }

    func testTouchLayoutHasUniqueIDsAndNormalizedCoordinates() {
        let layout = TouchLayout.standard
        let ids = layout.elements.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count, "Touch control IDs must be unique")
        XCTAssertTrue(layout.elements.allSatisfy { (0...1).contains($0.x) && (0...1).contains($0.y) })
        XCTAssertTrue(layout.elements.allSatisfy { $0.scale > 0 })
    }


    func testTouchLayoutSanitizesInvalidCoordinatesAndDuplicateIDs() {
        var layout = TouchLayout.standard
        layout.elements[0].x = 4
        layout.elements[0].y = -2
        layout.elements[0].scale = 10
        layout.elements.append(layout.elements[0])
        let repaired = layout.sanitized()
        XCTAssertEqual(repaired.elements.count, layout.elements.count - 1)
        XCTAssertEqual(repaired.elements[0].x, 0.98, accuracy: 0.0001)
        XCTAssertEqual(repaired.elements[0].y, 0.02, accuracy: 0.0001)
        XCTAssertEqual(repaired.elements[0].scale, 2.0, accuracy: 0.0001)
    }

    func testHandoffSchemeValidationRejectsMalformedInput() {
        XCTAssertEqual(HandoffLauncher.clean("my-game://"), "my-game")
        XCTAssertEqual(HandoffLauncher.clean("1invalid"), "")
        XCTAssertEqual(HandoffLauncher.clean("bad scheme"), "")
        XCTAssertEqual(HandoffLauncher.clean("javascript:alert(1)"), "")
    }

    func testAspectRatiosAreCorrect() {
        XCTAssertEqual(AspectOption.widescreen.ratio ?? 0, 16.0 / 9.0, accuracy: 0.0001)
        XCTAssertEqual(AspectOption.classic.ratio ?? 0, 4.0 / 3.0, accuracy: 0.0001)
        XCTAssertNil(AspectOption.screen.ratio)
    }


    func testUnknownRuntimeIsNotSilentlyMappedToDemo() {
        XCTAssertNil(RuntimeRegistry.descriptor(for: "not-installed"))
        XCTAssertEqual(RuntimeRegistry.descriptor(for: "demo")?.id, "demo")
    }

    func testDiagnosticRedactorRemovesURLCredentialsAndQuerySecrets() {
        let input = "Request failed: https://user:pass@example.com/download?token=secret#fragment"
        let output = DiagnosticRedactor.redactURLs(in: input)
        XCTAssertEqual(output, "Request failed: https://example.com/download")
        XCTAssertFalse(output.contains("secret"))
        XCTAssertFalse(output.contains("pass"))
    }

    func testDiagnosticRedactorLeavesOrdinaryTextUntouched() {
        let input = "Runtime failed with status code 17"
        XCTAssertEqual(DiagnosticRedactor.redactURLs(in: input), input)
    }

    func testNativeFrameworkNameValidationRejectsPathTraversal() {
        XCTAssertTrue(NativeFrameworkRuntime.isValidFrameworkName("ExampleCore"))
        XCTAssertTrue(NativeFrameworkRuntime.isValidFrameworkName("Core_2-arm64"))
        XCTAssertFalse(NativeFrameworkRuntime.isValidFrameworkName("../ExampleCore"))
        XCTAssertFalse(NativeFrameworkRuntime.isValidFrameworkName("Example/Core"))
        XCTAssertFalse(NativeFrameworkRuntime.isValidFrameworkName(""))
    }

    func testRuntimePreflightRejectsHandoffAsInProcessRuntime() {
        let game = GameEntry(title: "Switch title", runtimeID: "melonx")
        XCTAssertNotNil(RuntimeRegistry.preflight(for: game))
    }

    func testRuntimePreflightRejectsUnknownRuntime() {
        let game = GameEntry(title: "Unknown", runtimeID: "not-installed")
        XCTAssertTrue(RuntimeRegistry.preflight(for: game)?.contains("not registered") == true)
    }

    func testRuntimePreflightRejectsInvalidNativeFrameworkName() {
        let game = GameEntry(title: "Native", runtimeID: "native", libraryName: "../Injected")
        XCTAssertTrue(RuntimeRegistry.preflight(for: game)?.contains("valid embedded framework name") == true)
    }

    func testCompatibilityStatusesAreCompleteAndStable() {
        XCTAssertEqual(CompatibilityStatus.allCases.map(\.rawValue),
                       ["untested", "playable", "minorIssues", "majorIssues", "broken"])
    }

    // MARK: 0.5.0 performance work

    func testNewSettingsDecodeToSafeDefaultsAndTolerateBadValues() throws {
        let defaults = try JSONDecoder().decode(GameSettings.self, from: Data("{}".utf8))
        XCTAssertEqual(defaults.frameRateCap, .auto)
        XCTAssertTrue(defaults.dynamicResolution)
        let bad = try JSONDecoder().decode(GameSettings.self, from: Data("{\"frameRateCap\":77}".utf8))
        XCTAssertEqual(bad.frameRateCap, .auto)
        let sixty = try JSONDecoder().decode(GameSettings.self, from: Data("{\"frameRateCap\":60}".utf8))
        XCTAssertEqual(sixty.frameRateCap, .fps60)
    }

    func testSettingsRoundTripKeepsNewFields() throws {
        var settings = GameSettings()
        settings.frameRateCap = .fps30
        settings.dynamicResolution = false
        let data = try JSONEncoder().encode(settings)
        XCTAssertEqual(try JSONDecoder().decode(GameSettings.self, from: data), settings)
    }

    func testAdaptiveResolutionLowersScaleWhenTargetIsMissed() {
        var r = AdaptiveResolution()
        for _ in 0..<40 { r.update(fps: 30, targetFPS: 60, thermal: .nominal, lowPower: false) }
        XCTAssertEqual(r.scale, AdaptiveResolution.floorScale, accuracy: 0.0001)
    }

    func testAdaptiveResolutionIgnoresFrameRateWhenTargetIsUnknown() {
        var r = AdaptiveResolution()
        for _ in 0..<40 { r.update(fps: 30, targetFPS: 0, thermal: .nominal, lowPower: false) }
        XCTAssertEqual(r.scale, 1.0, accuracy: 0.0001)
    }

    func testAdaptiveResolutionRespectsThermalAndLowPowerCeilings() {
        var r = AdaptiveResolution()
        r.update(fps: 60, targetFPS: 60, thermal: .serious, lowPower: false)
        XCTAssertEqual(r.scale, 0.75, accuracy: 0.0001)
        r.update(fps: 60, targetFPS: 60, thermal: .critical, lowPower: false)
        XCTAssertEqual(r.scale, AdaptiveResolution.floorScale, accuracy: 0.0001)
        var lowPower = AdaptiveResolution()
        lowPower.update(fps: 0, targetFPS: 0, thermal: .nominal, lowPower: true)
        XCTAssertEqual(lowPower.scale, 0.8, accuracy: 0.0001)
    }

    func testAdaptiveResolutionRecoversSlowlyAndNeverExceedsOne() {
        var r = AdaptiveResolution()
        for _ in 0..<10 { r.update(fps: 30, targetFPS: 60, thermal: .nominal, lowPower: false) }
        let lowered = r.scale
        XCTAssertLessThan(lowered, 1.0)
        r.update(fps: 60, targetFPS: 60, thermal: .nominal, lowPower: false)
        XCTAssertEqual(r.scale, lowered, accuracy: 0.0001, "One good second must not raise the scale")
        for _ in 0..<200 { r.update(fps: 60, targetFPS: 60, thermal: .nominal, lowPower: false) }
        XCTAssertEqual(r.scale, 1.0, accuracy: 0.0001)
    }

    func testAdaptiveResolutionHoldsWhilePaused() {
        var r = AdaptiveResolution()
        for _ in 0..<10 { r.update(fps: 0, targetFPS: 60, thermal: .nominal, lowPower: false) }
        XCTAssertEqual(r.scale, 1.0, accuracy: 0.0001)
    }

    func testRadialDeadzoneRemovesDriftAndKeepsFullDeflection() {
        let drift = InputMath.radialDeadzone(x: 0.05, y: -0.04)
        XCTAssertEqual(drift.x, 0)
        XCTAssertEqual(drift.y, 0)
        let full = InputMath.radialDeadzone(x: 1, y: 0)
        XCTAssertEqual(full.x, 1, accuracy: 0.0001)
        let diagonal = InputMath.radialDeadzone(x: 0.7071, y: 0.7071)
        XCTAssertEqual(diagonal.x, diagonal.y, accuracy: 0.0001, "Diagonals must not be skewed")
    }

    func testFrameRateCapTitles() {
        XCTAssertEqual(FrameRateCap.allCases.map(\.title), ["Auto", "30", "60", "120"])
    }

    func testLegacyGameEntryDecodesNewLibraryFieldsToSafeDefaults() throws {
        let legacy = """
        {"title":"Legacy Game","runtimeID":"madeira"}
        """
        let game = try JSONDecoder().decode(GameEntry.self, from: Data(legacy.utf8))
        XCTAssertFalse(game.isFavorite)
        XCTAssertNil(game.category)
        XCTAssertTrue(game.tags.isEmpty)
        XCTAssertNil(game.artworkReference)
        XCTAssertNil(game.developer)
        XCTAssertNil(game.releaseYear)
        XCTAssertNil(game.summary)
    }

    func testGameLibraryMetadataRoundTripsAndNormalizesTags() throws {
        let game = GameEntry(
            title: "Example",
            runtimeID: "madeira",
            isFavorite: true,
            category: "RPG",
            tags: [" story ", "", "action", "story"],
            artworkReference: "local-artwork/example",
            developer: "Example Studio",
            releaseYear: 2024,
            summary: "A test game."
        )
        let data = try JSONEncoder().encode(game)
        let decoded = try JSONDecoder().decode(GameEntry.self, from: data)
        XCTAssertTrue(decoded.isFavorite)
        XCTAssertEqual(decoded.category, "RPG")
        XCTAssertEqual(decoded.tags, ["action", "story"])
        XCTAssertEqual(decoded.artworkReference, "local-artwork/example")
        XCTAssertEqual(decoded.developer, "Example Studio")
        XCTAssertEqual(decoded.releaseYear, 2024)
        XCTAssertEqual(decoded.summary, "A test game.")
    }

    
    func testLibraryQueryCombinesFavoriteCategoryAndMetadataSearch() {
        let recent = Date(timeIntervalSince1970: 200)
        let older = Date(timeIntervalSince1970: 100)
        let favorite = GameEntry(title: "Star Quest", runtimeID: "madeira",
                                 addedAt: recent, isFavorite: true, category: "RPG",
                                 tags: ["space"], developer: "North Studio",
                                 summary: "A distant adventure.")
        let ordinary = GameEntry(title: "Puzzle Box", runtimeID: "demo",
                                 addedAt: older, category: "Puzzle",
                                 summary: "A space-themed puzzle.")
        let results = GameLibraryQuery.apply(
            to: [ordinary, favorite],
            searchText: "NORTH",
            favoritesOnly: true,
            category: "RPG"
        )
        XCTAssertEqual(results.map(\.id), [favorite.id])
    }

    func testLibraryQuerySearchesRuntimeAndTagsAndTrimsWhitespace() {
        let game = GameEntry(title: "Example", runtimeID: "madeira",
                             tags: ["handheld", "action"])
        XCTAssertEqual(GameLibraryQuery.apply(to: [game], searchText: "  MADEIRA  ").map(\.id), [game.id])
        XCTAssertEqual(GameLibraryQuery.apply(to: [game], searchText: "HANDHELD").map(\.id), [game.id])
        XCTAssertTrue(GameLibraryQuery.apply(to: [game], searchText: "missing").isEmpty)
    }

    func testLibraryQueryOrdersByActivityThenStableTitle() {
        let date = Date(timeIntervalSince1970: 100)
        let zebra = GameEntry(title: "Zebra", runtimeID: "demo", addedAt: date)
        let alpha = GameEntry(title: "Alpha", runtimeID: "demo", addedAt: date)
        let mostRecent = GameEntry(title: "Recent", runtimeID: "demo",
                                   addedAt: date, lastPlayed: Date(timeIntervalSince1970: 200))
        let results = GameLibraryQuery.apply(to: [zebra, mostRecent, alpha])
        XCTAssertEqual(results.map(\.id), [mostRecent.id, alpha.id, zebra.id])
    }

    func testWindowsHandoffProfilesAreRegisteredAndNotEmbeddable() {
        for id in ["madeira", "porthole", "iridium", "playport"] {
            let descriptor = RuntimeRegistry.descriptor(for: id)
            XCTAssertNotNil(descriptor?.handoff, "\(id) must be a hand-off profile")
            XCTAssertNil(descriptor?.make, "\(id) must not be treated as an in-process runtime")
            XCTAssertFalse(descriptor?.handoff?.steps.isEmpty ?? true)
        }
    }
}
