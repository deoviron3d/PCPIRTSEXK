import Foundation
import Combine
import CryptoKit
import UIKit

// MARK: - Shared storage paths

enum PortDeckPaths {
    static func supportDirectory() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let directory = base.appendingPathComponent("PortDeck", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }
}

// MARK: - Compatibility records

enum CompatibilityStatus: String, Codable, CaseIterable, Identifiable {
    case untested, playable, minorIssues, majorIssues, broken
    var id: String { rawValue }
    var title: String {
        switch self {
        case .untested: return "Untested"
        case .playable: return "Playable"
        case .minorIssues: return "Playable with issues"
        case .majorIssues: return "Major issues"
        case .broken: return "Broken"
        }
    }
}

struct CompatibilityRecord: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var gameID: UUID
    var status: CompatibilityStatus = .untested
    var notes: String = ""
    var runtimeVersion: String = ""
    // Optional evidence fields preserve decoding of older compatibility records.
    var gameBuild: String?
    var deviceModel: String?
    var osVersion: String?
    var graphicsBackend: String?
    var settingsSummary: String?
    var updatedAt: Date = Date()

    private enum CodingKeys: String, CodingKey {
        case id, gameID, status, notes, runtimeVersion
        case gameBuild, deviceModel, osVersion, graphicsBackend, settingsSummary, updatedAt
    }

    // Preserve both default record creation and full evidence-record construction
    // while keeping the custom decoder for older persisted records.
    init(
        id: UUID = UUID(),
        gameID: UUID,
        status: CompatibilityStatus = .untested,
        notes: String = "",
        runtimeVersion: String = "",
        gameBuild: String? = nil,
        deviceModel: String? = nil,
        osVersion: String? = nil,
        graphicsBackend: String? = nil,
        settingsSummary: String? = nil,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.gameID = gameID
        self.status = status
        self.notes = notes
        self.runtimeVersion = runtimeVersion
        self.gameBuild = gameBuild
        self.deviceModel = deviceModel
        self.osVersion = osVersion
        self.graphicsBackend = graphicsBackend
        self.settingsSummary = settingsSummary
        self.updatedAt = updatedAt
    }

    // Synthesized Codable requires every non-optional property, even when it has
    // a declaration-time default. Decode legacy records with safe defaults.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        gameID = try values.decode(UUID.self, forKey: .gameID)
        status = try values.decodeIfPresent(CompatibilityStatus.self, forKey: .status) ?? .untested
        notes = try values.decodeIfPresent(String.self, forKey: .notes) ?? ""
        runtimeVersion = try values.decodeIfPresent(String.self, forKey: .runtimeVersion) ?? ""
        gameBuild = try values.decodeIfPresent(String.self, forKey: .gameBuild)
        deviceModel = try values.decodeIfPresent(String.self, forKey: .deviceModel)
        osVersion = try values.decodeIfPresent(String.self, forKey: .osVersion)
        graphicsBackend = try values.decodeIfPresent(String.self, forKey: .graphicsBackend)
        settingsSummary = try values.decodeIfPresent(String.self, forKey: .settingsSummary)
        updatedAt = try values.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
    }

    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(gameID, forKey: .gameID)
        try values.encode(status, forKey: .status)
        try values.encode(notes, forKey: .notes)
        try values.encode(runtimeVersion, forKey: .runtimeVersion)
        try values.encodeIfPresent(gameBuild, forKey: .gameBuild)
        try values.encodeIfPresent(deviceModel, forKey: .deviceModel)
        try values.encodeIfPresent(osVersion, forKey: .osVersion)
        try values.encodeIfPresent(graphicsBackend, forKey: .graphicsBackend)
        try values.encodeIfPresent(settingsSummary, forKey: .settingsSummary)
        try values.encode(updatedAt, forKey: .updatedAt)
    }
}

@MainActor
final class CompatibilityStore: ObservableObject {
    @Published private(set) var records: [CompatibilityRecord] = []
    private let url: URL

    init() {
        url = PortDeckPaths.supportDirectory().appendingPathComponent("compatibility.json")
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([CompatibilityRecord].self, from: data) {
            records = decoded
        }
    }

    func record(for gameID: UUID) -> CompatibilityRecord {
        records.first(where: { $0.gameID == gameID }) ?? CompatibilityRecord(gameID: gameID)
    }

    func update(_ record: CompatibilityRecord) {
        var value = record
        value.updatedAt = Date()
        if let index = records.firstIndex(where: { $0.gameID == value.gameID }) {
            records[index] = value
        } else {
            records.append(value)
        }
        persist()
    }

    func remove(gameID: UUID) {
        records.removeAll { $0.gameID == gameID }
        persist()
    }

    private func persist() {
        do {
            let data = try JSONEncoder.portdeck.encode(records)
            try data.write(to: url, options: .atomic)
        } catch { Diagnostics.shared.record("compatibility", "Could not save compatibility data: \(error.localizedDescription)") }
    }

}

// MARK: - Save data backups

struct SaveBackup: Identifiable, Codable, Equatable {
    var id: UUID
    var gameID: UUID
    var createdAt: Date
    var sourceName: String
    var byteCount: Int64
    var folderName: String
}

enum SaveBackupError: LocalizedError {
    case noFolder, missingSource, destinationExists, invalidBackup, gameMismatch
    var errorDescription: String? {
        switch self {
        case .noFolder: return "Choose a game folder before creating a backup."
        case .missingSource: return "The original game folder is no longer available."
        case .destinationExists: return "A restore staging folder already exists. Try again after restarting the app."
        case .invalidBackup: return "The backup record is invalid or points outside PortDeck's backup folder."
        case .gameMismatch: return "This backup belongs to a different game."
        }
    }
}

private enum FileTree {
    static func size(at url: URL) -> Int64 {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) else { return 0 }
        if !isDirectory.boolValue {
            let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
            return (attributes?[.size] as? NSNumber)?.int64Value ?? 0
        }
        guard let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        return enumerator.reduce(Int64(0)) { total, item in
            guard let file = item as? URL,
                  let size = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize else { return total }
            return total + Int64(size)
        }
    }
}

@MainActor
final class SaveBackupStore: ObservableObject {
    @Published private(set) var backups: [SaveBackup] = []
    private let root: URL
    private let indexURL: URL

    init() {
        root = PortDeckPaths.supportDirectory().appendingPathComponent("SaveBackups", isDirectory: true)
        indexURL = PortDeckPaths.supportDirectory().appendingPathComponent("save-backups.json")
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        if let data = try? Data(contentsOf: indexURL),
           let decoded = try? JSONDecoder.portdeck.decode([SaveBackup].self, from: data) { backups = decoded }
    }

    func createBackup(for game: GameEntry) async throws {
        guard let source = game.resolveURL() else { throw SaveBackupError.noFolder }
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: source.path, isDirectory: &isDirectory) else { throw SaveBackupError.missingSource }
        let id = UUID()
        let folderName = "\(game.id.uuidString)-\(id.uuidString)"
        let destination = root.appendingPathComponent(folderName, isDirectory: true)
        let size = try await Task.detached(priority: .utility) {
            try FileManager.default.copyItem(at: source, to: destination)
            return FileTree.size(at: destination)
        }.value
        backups.insert(SaveBackup(id: id, gameID: game.id, createdAt: Date(), sourceName: source.lastPathComponent,
                                  byteCount: size, folderName: folderName), at: 0)
        persist()
        Diagnostics.shared.record("saves", "Created backup for game \(game.id.uuidString); \(size) bytes.")
    }

    /// Restores transactionally: copy backup to a sibling staging folder, move current data aside,
    /// then swap. If the final move fails, the original folder is put back.
    func restore(_ backup: SaveBackup, to game: GameEntry) async throws {
        guard backup.gameID == game.id else { throw SaveBackupError.gameMismatch }
        guard let source = game.resolveURL() else { throw SaveBackupError.noFolder }
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        let saved = try validatedBackupURL(for: backup)
        guard FileManager.default.fileExists(atPath: saved.path) else { throw SaveBackupError.missingSource }
        let staging = source.deletingLastPathComponent().appendingPathComponent(".portdeck-restore-\(UUID().uuidString)")
        let previous = source.deletingLastPathComponent().appendingPathComponent(".portdeck-previous-\(UUID().uuidString)")
        guard !FileManager.default.fileExists(atPath: staging.path), !FileManager.default.fileExists(atPath: previous.path) else { throw SaveBackupError.destinationExists }
        try await Task.detached(priority: .utility) {
            let manager = FileManager.default
            try manager.copyItem(at: saved, to: staging)
            do {
                try manager.moveItem(at: source, to: previous)
                do {
                    try manager.moveItem(at: staging, to: source)
                    try? manager.removeItem(at: previous)
                } catch {
                    try? manager.moveItem(at: previous, to: source)
                    throw error
                }
            } catch {
                try? manager.removeItem(at: staging)
                throw error
            }
        }.value
        Diagnostics.shared.record("saves", "Restored backup \(backup.id.uuidString) for game \(game.id.uuidString).")
    }

    func delete(_ backup: SaveBackup) throws {
        let location = try validatedBackupURL(for: backup)
        if FileManager.default.fileExists(atPath: location.path) {
            try FileManager.default.removeItem(at: location)
        }
        backups.removeAll { $0.id == backup.id }
        persist()
    }

    private func validatedBackupURL(for backup: SaveBackup) throws -> URL {
        // Derive the only permitted directory name from the UUIDs instead of trusting
        // the persisted folderName. This prevents a modified index from traversing out
        // of the backup root during restore or deletion.
        let expectedName = "\(backup.gameID.uuidString)-\(backup.id.uuidString)"
        guard backup.folderName == expectedName else { throw SaveBackupError.invalidBackup }
        let candidate = root.appendingPathComponent(expectedName, isDirectory: true).standardizedFileURL
        guard candidate.deletingLastPathComponent() == root.standardizedFileURL else {
            throw SaveBackupError.invalidBackup
        }
        return candidate
    }

    private func persist() {
        do { try JSONEncoder.portdeck.encode(backups).write(to: indexURL, options: .atomic) }
        catch { Diagnostics.shared.record("saves", "Could not persist backup index: \(error.localizedDescription)") }
    }
}

// MARK: - Downloads

struct DownloadItem: Codable, Identifiable, Equatable {
    enum State: String, Codable { case queued, downloading, completed, failed, cancelled }
    var id: UUID = UUID()
    var title: String
    var remoteURL: URL
    var expectedSHA256: String?
    var state: State = .queued
    var progress: Double = 0
    var localFilename: String?
    var errorMessage: String?
    var createdAt: Date = Date()
}

private final class DownloadProgressDelegate: NSObject, URLSessionDownloadDelegate {
    var onProgress: ((UUID, Int64, Int64) -> Void)?
    private let lock = NSLock()
    private var currentItemID: UUID?

    func setCurrentItemID(_ id: UUID?) {
        lock.lock()
        currentItemID = id
        lock.unlock()
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        lock.lock()
        let id = currentItemID
        lock.unlock()
        if let id {
            onProgress?(id, totalBytesWritten, totalBytesExpectedToWrite)
        }
    }

    func urlSession(_ session: URLSession,
                    downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {
        // The async download(from:) call handles the returned temporary file.
    }
}

@MainActor
final class DownloadQueue: ObservableObject {
    @Published private(set) var items: [DownloadItem] = []
    @Published private(set) var activeID: UUID?
    private let session: URLSession
    private let progressDelegate: DownloadProgressDelegate
    private let destination: URL
    private let indexURL: URL
    private var task: Task<Void, Never>?

    init() {
        destination = PortDeckPaths.supportDirectory().appendingPathComponent("Downloads", isDirectory: true)
        indexURL = PortDeckPaths.supportDirectory().appendingPathComponent("downloads.json")
        try? FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 60
        configuration.timeoutIntervalForResource = 60 * 60 * 6
        let delegate = DownloadProgressDelegate()
        progressDelegate = delegate
        session = URLSession(configuration: configuration, delegate: delegate, delegateQueue: nil)
        if let data = try? Data(contentsOf: indexURL),
           let decoded = try? JSONDecoder.portdeck.decode([DownloadItem].self, from: data) {
            items = decoded.map { item in
                var copy = item
                if copy.state == .downloading { copy.state = .queued; copy.progress = 0 }
                return copy
            }
            persist()
        }
        delegate.onProgress = { [weak self] id, written, expected in
            Task { @MainActor [weak self] in
                self?.updateProgress(for: id, written: written, expected: expected)
            }
        }
        processNext()
    }

    func enqueue(title: String, url: URL, expectedSHA256: String? = nil) throws {
        guard ["https", "http"].contains(url.scheme?.lowercased() ?? ""), url.host != nil else {
            throw RuntimeError.message("Download URL must be a valid HTTP or HTTPS URL.")
        }
        if let hash = expectedSHA256, (hash.count != 64 || hash.range(of: "^[A-Fa-f0-9]{64}$", options: .regularExpression) == nil) {
            throw RuntimeError.message("SHA-256 must contain exactly 64 hexadecimal characters.")
        }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        items.append(DownloadItem(title: cleanTitle.isEmpty ? "Download" : cleanTitle, remoteURL: url,
                                  expectedSHA256: expectedSHA256?.lowercased()))
        persist()
        processNext()
    }

    func localURL(for item: DownloadItem) -> URL? {
        guard item.state == .completed, let filename = item.localFilename,
              Self.safeFilename(filename, fallback: "") == filename,
              filename != ".", filename != ".." else { return nil }
        let url = destination.appendingPathComponent(filename).standardizedFileURL
        guard url.deletingLastPathComponent() == destination.standardizedFileURL,
              FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }

    func retry(_ id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].state = .queued
        items[index].progress = 0
        items[index].errorMessage = nil
        persist()
        processNext()
    }

    func remove(_ id: UUID) {
        if activeID == id { cancel() }
        items.removeAll { $0.id == id }
        persist()
    }

    func cancel() {
        // Keep the task slot occupied until its cancellation handler/defer runs. This
        // prevents a second download from racing the first task's cleanup.
        task?.cancel()
        persist()
    }

    private func processNext() {
        guard task == nil, let index = items.firstIndex(where: { $0.state == .queued }) else { return }
        let item = items[index]
        guard ["https", "http"].contains(item.remoteURL.scheme?.lowercased() ?? ""), item.remoteURL.host != nil else {
            items[index].state = .failed
            items[index].errorMessage = "Saved download URL is invalid. Remove it and add a valid HTTP/HTTPS URL."
            persist()
            return
        }
        activeID = item.id
        progressDelegate.setCurrentItemID(item.id)
        items[index].state = .downloading
        persist()
        task = Task { [weak self] in
            guard let self else { return }
            await self.download(item)
        }
    }

    private func download(_ item: DownloadItem) async {
        defer {
            progressDelegate.setCurrentItemID(nil)
            task = nil
            activeID = nil
            processNext()
        }
        do {
            let (temporary, response) = try await session.download(from: item.remoteURL)
            try Task.checkCancellation()
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                throw RuntimeError.message("The server did not return a successful download response.")
            }
            let filename = Self.safeFilename(response.suggestedFilename ?? item.remoteURL.lastPathComponent, fallback: item.id.uuidString)
            var target = destination.appendingPathComponent(filename)
            if FileManager.default.fileExists(atPath: target.path) {
                let sourceName = target.deletingPathExtension().lastPathComponent
                let suffix = target.pathExtension
                let uniqueName = suffix.isEmpty ? "\(sourceName)-\(item.id.uuidString.prefix(8))" : "\(sourceName)-\(item.id.uuidString.prefix(8)).\(suffix)"
                target = destination.appendingPathComponent(uniqueName)
            }
            guard !FileManager.default.fileExists(atPath: target.path) else {
                throw RuntimeError.message("A file with the generated download name already exists. Rename the existing file and retry.")
            }
            try FileManager.default.moveItem(at: temporary, to: target)
            if let expected = item.expectedSHA256 {
                let actual = try Self.sha256(of: target)
                guard actual == expected else {
                    try? FileManager.default.removeItem(at: target)
                    throw RuntimeError.message("SHA-256 verification failed. The downloaded file was removed.")
                }
            }
            if let index = items.firstIndex(where: { $0.id == item.id }) {
                items[index].state = .completed
                items[index].progress = 1
                items[index].localFilename = filename
                items[index].errorMessage = nil
            }
            Diagnostics.shared.record("downloads", "Completed download \(item.id.uuidString), \(filename).")
        } catch is CancellationError {
            markCancelled(item.id)
        } catch let error as URLError where error.code == .cancelled {
            markCancelled(item.id)
        } catch {
            if let index = items.firstIndex(where: { $0.id == item.id }) {
                items[index].state = .failed
                items[index].errorMessage = error.localizedDescription
            }
            Diagnostics.shared.record("downloads", "Download failed for \(item.id.uuidString): \(error.localizedDescription)")
        }
        persist()
    }

    private func updateProgress(for id: UUID, written: Int64, expected: Int64) {
        guard expected > 0, let index = items.firstIndex(where: { $0.id == id }),
              items[index].state == .downloading else { return }
        items[index].progress = min(1, Double(written) / Double(expected))
    }

    private func markCancelled(_ id: UUID) {
        if let index = items.firstIndex(where: { $0.id == id }) {
            items[index].state = .cancelled
            items[index].progress = 0
        }
    }

    private func persist() {
        do { try JSONEncoder.portdeck.encode(items).write(to: indexURL, options: .atomic) }
        catch { Diagnostics.shared.record("downloads", "Could not persist download queue: \(error.localizedDescription)") }
    }

    private static func safeFilename(_ proposed: String, fallback: String) -> String {
        let cleaned = proposed.replacingOccurrences(of: "[^A-Za-z0-9._-]", with: "_", options: .regularExpression)
        return cleaned.isEmpty || cleaned == "." || cleaned == ".." ? fallback : cleaned
    }

    private static func sha256(of url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let chunk = try handle.read(upToCount: 1_048_576) ?? Data()
            if chunk.isEmpty { break }
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - Diagnostics

struct DiagnosticEvent: Codable {
    var timestamp: Date
    var category: String
    var message: String
}

enum DiagnosticRedactor {
    static func redactURLs(in text: String) -> String {
        guard let expression = try? NSRegularExpression(pattern: #"https?://[^\s\"'<>]+"#, options: [.caseInsensitive]) else {
            return text
        }
        let nsText = text as NSString
        let matches = expression.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        var result = text
        for match in matches.reversed() {
            let raw = nsText.substring(with: match.range)
            guard var components = URLComponents(string: raw) else { continue }
            components.user = nil
            components.password = nil
            components.query = nil
            components.fragment = nil
            let replacement = components.string ?? "[redacted URL]"
            if let range = Range(match.range, in: result) {
                result.replaceSubrange(range, with: replacement)
            }
        }
        return result
    }
}

final class Diagnostics {
    static let shared = Diagnostics()
    private let queue = DispatchQueue(label: "com.portdeck.diagnostics")
    private let fileURL = PortDeckPaths.supportDirectory().appendingPathComponent("diagnostics.jsonl")
    private let formatter = ISO8601DateFormatter()
    private init() {}

    func record(_ category: String, _ message: String) {
        // Error descriptions can contain complete URLs, including signed query strings.
        // Redact those before persisting diagnostics so exported logs do not leak tokens.
        let safeCategory = String(category.prefix(64))
        let safeMessage = DiagnosticRedactor.redactURLs(in: String(message.prefix(2_000)))
        queue.async { [fileURL] in
            let event = DiagnosticEvent(timestamp: Date(), category: safeCategory, message: safeMessage)
            guard let data = try? JSONEncoder.portdeck.encode(event),
                  var line = String(data: data, encoding: .utf8) else { return }
            line += "\n"
            let encoded = Data(line.utf8)
            // Keep the on-device log bounded. Preserve the previous generation as a
            // small recovery file rather than allowing diagnostics to grow forever.
            if let attributes = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
               let size = attributes[.size] as? NSNumber, size.intValue + encoded.count > 2 * 1_024 * 1_024 {
                let previous = fileURL.appendingPathExtension("previous")
                try? FileManager.default.removeItem(at: previous)
                try? FileManager.default.moveItem(at: fileURL, to: previous)
            }
            if let handle = try? FileHandle(forWritingTo: fileURL) {
                defer { try? handle.close() }
                try? handle.seekToEnd()
                try? handle.write(contentsOf: encoded)
            } else { try? encoded.write(to: fileURL, options: .atomic) }
        }
    }

    func exportURL() throws -> URL {
        try queue.sync {
            let output = FileManager.default.temporaryDirectory.appendingPathComponent("PortDeck-Diagnostics-\(UUID().uuidString).log")
            let header = "PortDeck diagnostics export\nGenerated: \(formatter.string(from: Date()))\nGame files and save contents are not included. URL credentials, query strings, and fragments are redacted. Review this log before sharing because diagnostic error text may still contain identifying details.\n\n"
            let body = (try? String(contentsOf: fileURL, encoding: .utf8)) ?? "No diagnostic events recorded.\n"
            try Data((header + body).utf8).write(to: output, options: .atomic)
            return output
        }
    }
}

extension JSONEncoder {
    static var portdeck: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }
}

extension JSONDecoder {
    static var portdeck: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
