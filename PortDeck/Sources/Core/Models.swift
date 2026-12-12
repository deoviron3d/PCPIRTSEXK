import Foundation
import CoreGraphics

enum DisplayMode: String, Codable, CaseIterable, Identifiable {
    case fit, fill
    var id: String { rawValue }
    var title: String { self == .fit ? "Fit" : "Fill" }
}

enum AspectOption: String, Codable, CaseIterable, Identifiable {
    case screen, widescreen, classic
    var id: String { rawValue }
    var title: String {
        switch self {
        case .screen: return "Screen"
        case .widescreen: return "16:9"
        case .classic: return "4:3"
        }
    }
    /// nil means "use the screen's own aspect ratio".
    var ratio: CGFloat? {
        switch self {
        case .screen: return nil
        case .widescreen: return 16.0 / 9.0
        case .classic: return 4.0 / 3.0
        }
    }
}

enum AdsMode: String, Codable, CaseIterable, Identifiable {
    case hold, tap
    var id: String { rawValue }
    var title: String { self == .hold ? "Hold" : "Tap" }
}

/// Frame-rate target. `auto` leaves pacing to the core and the display.
enum FrameRateCap: Int, Codable, CaseIterable, Identifiable {
    case auto = 0, fps30 = 30, fps60 = 60, fps120 = 120
    var id: Int { rawValue }
    var title: String { self == .auto ? "Auto" : String(rawValue) }
}

struct GameSettings: Codable, Equatable {
    var displayMode: DisplayMode = .fit
    var aspect: AspectOption = .screen
    var resolutionScale: Double = 1.0
    var showHUD: Bool = true
    var touchOpacity: Double = 0.55
    var lookSensitivity: Double = 1.0
    var adsMode: AdsMode = .hold
    var hideTouchWithGamepad: Bool = true
    var frameRateCap: FrameRateCap = .auto
    /// Lowers the render resolution automatically when the device runs hot, is in Low Power
    /// Mode, or (with an explicit frame-rate target) cannot hold that target.
    var dynamicResolution: Bool = true

    enum CodingKeys: String, CodingKey {
        case displayMode, aspect, resolutionScale, showHUD, touchOpacity
        case lookSensitivity, adsMode, hideTouchWithGamepad
        case frameRateCap, dynamicResolution
    }

    init() {}

    // Tolerant decoding so older saved libraries keep working when settings are added.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        displayMode = try c.decodeIfPresent(DisplayMode.self, forKey: .displayMode) ?? .fit
        aspect = try c.decodeIfPresent(AspectOption.self, forKey: .aspect) ?? .screen
        resolutionScale = min(1.0, max(0.4, try c.decodeIfPresent(Double.self, forKey: .resolutionScale) ?? 1.0))
        showHUD = try c.decodeIfPresent(Bool.self, forKey: .showHUD) ?? true
        touchOpacity = min(1.0, max(0.2, try c.decodeIfPresent(Double.self, forKey: .touchOpacity) ?? 0.55))
        lookSensitivity = min(3.0, max(0.3, try c.decodeIfPresent(Double.self, forKey: .lookSensitivity) ?? 1.0))
        adsMode = try c.decodeIfPresent(AdsMode.self, forKey: .adsMode) ?? .hold
        hideTouchWithGamepad = try c.decodeIfPresent(Bool.self, forKey: .hideTouchWithGamepad) ?? true
        frameRateCap = (try? c.decodeIfPresent(FrameRateCap.self, forKey: .frameRateCap)) ?? .auto
        dynamicResolution = try c.decodeIfPresent(Bool.self, forKey: .dynamicResolution) ?? true
    }
}

struct GameEntry: Codable, Identifiable, Equatable {
    var id: UUID
    var title: String
    var runtimeID: String
    /// Name of the embedded core framework (native runtime only).
    var libraryName: String?
    /// Bookmark to the game folder/file the user picked.
    var bookmark: Data?
    /// Hand-off cores only: the executable to pick inside the game folder, and the app's URL scheme.
    var exeName: String?
    var handoffScheme: String?
    var handoffAppName: String?
    var settings: GameSettings
    var addedAt: Date
    var lastPlayed: Date?

    init(id: UUID = UUID(), title: String, runtimeID: String, libraryName: String? = nil,
         bookmark: Data? = nil, exeName: String? = nil, handoffScheme: String? = nil,
         handoffAppName: String? = nil, settings: GameSettings = GameSettings(),
         addedAt: Date = Date(), lastPlayed: Date? = nil) {
        self.id = id
        self.title = title
        self.runtimeID = runtimeID
        self.libraryName = libraryName
        self.bookmark = bookmark
        self.exeName = exeName
        self.handoffScheme = handoffScheme
        self.handoffAppName = handoffAppName
        self.settings = settings
        self.addedAt = addedAt
        self.lastPlayed = lastPlayed
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, runtimeID, libraryName, bookmark, exeName, handoffScheme
        case handoffAppName, settings, addedAt, lastPlayed
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try values.decode(String.self, forKey: .title)
        runtimeID = try values.decodeIfPresent(String.self, forKey: .runtimeID) ?? "unconfigured"
        libraryName = try values.decodeIfPresent(String.self, forKey: .libraryName)
        bookmark = try values.decodeIfPresent(Data.self, forKey: .bookmark)
        exeName = try values.decodeIfPresent(String.self, forKey: .exeName)
        handoffScheme = try values.decodeIfPresent(String.self, forKey: .handoffScheme)
        handoffAppName = try values.decodeIfPresent(String.self, forKey: .handoffAppName)
        settings = try values.decodeIfPresent(GameSettings.self, forKey: .settings) ?? GameSettings()
        addedAt = try values.decodeIfPresent(Date.self, forKey: .addedAt) ?? Date()
        lastPlayed = try values.decodeIfPresent(Date.self, forKey: .lastPlayed)
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(title, forKey: .title)
        try values.encode(runtimeID, forKey: .runtimeID)
        try values.encodeIfPresent(libraryName, forKey: .libraryName)
        try values.encodeIfPresent(bookmark, forKey: .bookmark)
        try values.encodeIfPresent(exeName, forKey: .exeName)
        try values.encodeIfPresent(handoffScheme, forKey: .handoffScheme)
        try values.encodeIfPresent(handoffAppName, forKey: .handoffAppName)
        try values.encode(settings, forKey: .settings)
        try values.encode(addedAt, forKey: .addedAt)
        try values.encodeIfPresent(lastPlayed, forKey: .lastPlayed)
    }

    func resolveURL() -> URL? { resolveBookmark()?.url }

    /// Resolves the saved bookmark and reports whether iOS considers it stale. A stale bookmark
    /// still works once, but should be re-created or it will stop resolving later (for example
    /// after an iOS update or the folder being moved).
    func resolveBookmark() -> (url: URL, isStale: Bool)? {
        guard let bookmark else { return nil }
        var stale = false
        guard let url = try? URL(
            resolvingBookmarkData: bookmark,
            options: [],
            relativeTo: nil,
            bookmarkDataIsStale: &stale
        ) else { return nil }
        return (url, stale)
    }
}
