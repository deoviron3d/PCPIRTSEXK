import XCTest
import Foundation
@testable import PortDeck

final class PortDeckTests: XCTestCase {
    func testMadeiraLibraryExportPreservesStableIDsAndOnlyPortableMetadata() throws {
        let firstID = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
        let secondID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let game = GameEntry(
            id: firstID,
            title: "Exported Game",
            runtimeID: "madeira",
            libraryName: "PrivateCore",
            bookmark: Data([1, 2, 3]),
            exeName: "private.exe",
            handoffScheme: "private-scheme",
            handoffAppName: "Private App",
            addedAt: Date(timeIntervalSince1970: 1_765_000_000),
            lastPlayed: nil,
            isFavorite: true,
            category: "RPG",
            tags: ["story"],
            artworkReference: "/private/user/Library/Application Support/artwork/game.png",
            developer: "Studio",
            releaseYear: 2024,
            summary: "Portable summary"
        )
        let other = GameEntry(id: secondID, title: "Second", runtimeID: "demo")
        let fixedDate = Date(timeIntervalSince1970: 1_765_000_100)

        let export = MadeiraLibraryExport(games: [game, other], createdAt: fixedDate)
        let data = try export.encodedData()
        let decoded = try JSONDecoder().decode(MadeiraLibraryExport.self, from: data)

        XCTAssertEqual(decoded.format, "com.portdeck.library-export")
        XCTAssertEqual(decoded.formatVersion, 1)
        XCTAssertTrue(decoded.createdAt.hasSuffix("Z"))
        XCTAssertEqual(decoded.games.map(\.portDeckID), [secondID, firstID])
        let exportedGame = try XCTUnwrap(decoded.games.first(where: { $0.portDeckID == firstID }))
        XCTAssertEqual(exportedGame.title, "Exported Game")
        XCTAssertEqual(exportedGame.category, "RPG")
        XCTAssertEqual(exportedGame.tags, ["story"])
        XCTAssertEqual(exportedGame.developer, "Studio")
        XCTAssertEqual(exportedGame.releaseYear, 2024)
        XCTAssertEqual(exportedGame.summary, "Portable summary")
        XCTAssertTrue(exportedGame.isFavorite)
        XCTAssertNil(exportedGame.lastPlayed)

        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let records = try XCTUnwrap(object["games"] as? [[String: Any]])
        let record = try XCTUnwrap(records.first(where: { ($0["portDeckID"] as? String) == firstID.uuidString }))
        XCTAssertNotNil(record["lastPlayed"] as? NSNull)
        XCTAssertNil(record["runtimeID"])
        XCTAssertNil(record["libraryName"])
        XCTAssertNil(record["bookmark"])
        XCTAssertNil(record["exeName"])
        XCTAssertNil(record["handoffScheme"])
        XCTAssertNil(record["handoffAppName"])
        XCTAssertNil(record["artworkReference"], "Artwork references may expose private local paths or remote URLs.")
        XCTAssertNil(record["settings"])
    }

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

    func testMadeiraDiscoveryImportDecodesStableIdentitiesForReview() throws {
        let madeiraID = UUID(uuidString: "00000000-0000-0000-0000-000000000010")!
        let portDeckID = UUID(uuidString: "00000000-0000-0000-0000-000000000020")!
        let payload: [String: Any] = [
            "format": MadeiraDiscoveryImport.expectedFormat,
            "formatVersion": 1,
            "games": [[
                "id": madeiraID.uuidString,
                "portDeckID": portDeckID.uuidString,
                "title": "  Imported title  "
            ]]
        ]
        let data = try JSONSerialization.data(withJSONObject: payload)
        let snapshot = try MadeiraDiscoveryImport.decode(data)
        XCTAssertEqual(snapshot.games.count, 1)
        XCTAssertEqual(snapshot.games[0].id, madeiraID)
        XCTAssertEqual(snapshot.games[0].portDeckID, portDeckID)
        XCTAssertEqual(snapshot.games[0].title, "  Imported title  ")
    }

    func testMadeiraDiscoveryImportRejectsUnknownFormatAndVersion() throws {
        func data(format: String, version: Int) throws -> Data {
            try JSONSerialization.data(withJSONObject: [
                "format": format, "formatVersion": version,
                "games": [["id": UUID().uuidString, "title": "Game"]]
            ])
        }
        XCTAssertThrowsError(try MadeiraDiscoveryImport.decode(data(format: "other", version: 1))) {
            XCTAssertEqual($0 as? MadeiraDiscoveryImport.ImportError, .unsupportedFormat)
        }
        XCTAssertThrowsError(try MadeiraDiscoveryImport.decode(data(
            format: MadeiraDiscoveryImport.expectedFormat, version: 2
        ))) {
            XCTAssertEqual($0 as? MadeiraDiscoveryImport.ImportError, .unsupportedVersion(2))
        }
    }

    func testMadeiraDiscoveryImportRejectsEmptyDuplicateAndInvalidRecords() throws {
        func data(_ games: [[String: Any]]) throws -> Data {
            try JSONSerialization.data(withJSONObject: [
                "format": MadeiraDiscoveryImport.expectedFormat,
                "formatVersion": 1, "games": games
            ])
        }
        XCTAssertThrowsError(try MadeiraDiscoveryImport.decode(data([]))) {
            XCTAssertEqual($0 as? MadeiraDiscoveryImport.ImportError, .emptyLibrary)
        }
        let madeiraID = UUID().uuidString
        let duplicateMadeira = [
            ["id": madeiraID, "title": "One"],
            ["id": madeiraID, "title": "Two"]
        ]
        XCTAssertThrowsError(try MadeiraDiscoveryImport.decode(data(duplicateMadeira))) {
            XCTAssertEqual($0 as? MadeiraDiscoveryImport.ImportError, .duplicateMadeiraID)
        }
        let sharedPortDeckID = UUID().uuidString
        let duplicatePortDeck = [
            ["id": UUID().uuidString, "portDeckID": sharedPortDeckID, "title": "One"],
            ["id": UUID().uuidString, "portDeckID": sharedPortDeckID, "title": "Two"]
        ]
        XCTAssertThrowsError(try MadeiraDiscoveryImport.decode(data(duplicatePortDeck))) {
            XCTAssertEqual($0 as? MadeiraDiscoveryImport.ImportError, .duplicatePortDeckID)
        }
        XCTAssertThrowsError(try MadeiraDiscoveryImport.decode(data([
            ["id": UUID().uuidString, "title": "   "]
        ]))) {
            XCTAssertEqual($0 as? MadeiraDiscoveryImport.ImportError, .invalidTitle)
        }
    }


    func testMadeiraDiscoveryImportRejectsMoreThanMaximumGameCount() throws {
        let games = (0...MadeiraDiscoveryImport.maximumGames).map { index in
            [
                "id": UUID().uuidString,
                "title": "Game \\(index)"
            ]
        }
        let payload: [String: Any] = [
            "format": MadeiraDiscoveryImport.expectedFormat,
            "formatVersion": MadeiraDiscoveryImport.supportedVersion,
            "games": games
        ]
        let data = try JSONSerialization.data(withJSONObject: payload)

        XCTAssertThrowsError(try MadeiraDiscoveryImport.decode(data)) {
            XCTAssertEqual($0 as? MadeiraDiscoveryImport.ImportError, .tooManyGames)
        }
    }

    func testMadeiraDiscoveryImportEnforcesTitleLengthBoundary() throws {
        func payload(title: String) throws -> Data {
            try JSONSerialization.data(withJSONObject: [
                "format": MadeiraDiscoveryImport.expectedFormat,
                "formatVersion": MadeiraDiscoveryImport.supportedVersion,
                "games": [[
                    "id": UUID().uuidString,
                    "title": title
                ]]
            ])
        }

        let maximumTitle = String(repeating: "A", count: MadeiraDiscoveryImport.maximumTitleLength)
        XCTAssertNoThrow(try MadeiraDiscoveryImport.decode(payload(title: maximumTitle)))

        let oversizedTitle = maximumTitle + "A"
        XCTAssertThrowsError(try MadeiraDiscoveryImport.decode(payload(title: oversizedTitle))) {
            XCTAssertEqual($0 as? MadeiraDiscoveryImport.ImportError, .invalidTitle)
        }
    }

    func testMadeiraDiscoveryImportRejectsOversizedPayloadBeforeDecoding() {
        let data = Data(repeating: 0x20, count: MadeiraDiscoveryImport.maximumBytes + 1)
        XCTAssertThrowsError(try MadeiraDiscoveryImport.decode(data)) {
            XCTAssertEqual($0 as? MadeiraDiscoveryImport.ImportError, .payloadTooLarge)
        }
    }


}
