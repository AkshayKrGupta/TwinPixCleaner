import Foundation
import CryptoKit

/// Disk-backed metadata-only cache for Smart Cleanup analysis results.
/// Stores only category tags, sharpness score, face summary, and file metadata —
/// **never** raw OCR text — with owner-only (`0o600`) file permissions.
public enum SmartIndexCache {

    public struct CachedEntry: Codable, Equatable, Sendable {
        public let fileSize: Int64
        public let creationDate: Date?
        public let sharpnessScore: Float
        public let faceSummary: FaceSummary
        public let matches: [BucketMatch]

        public init(
            fileSize: Int64,
            creationDate: Date?,
            sharpnessScore: Float,
            faceSummary: FaceSummary,
            matches: [BucketMatch]
        ) {
            self.fileSize = fileSize
            self.creationDate = creationDate
            self.sharpnessScore = sharpnessScore
            self.faceSummary = faceSummary
            self.matches = matches
        }
    }

    static let maxDecodePixelSize = 1024

    static func cacheDirectory() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let dir = base
            .appendingPathComponent("TwinPixCleaner", isDirectory: true)
            .appendingPathComponent("smart-index", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func fullCacheKey(contentKey: String, version: Int = PhotoClassifier.classifierVersion) -> String {
        "\(contentKey)|smart-v\(version)|\(maxDecodePixelSize)"
    }

    static func cacheFileURL(forCacheKey key: String) throws -> URL {
        let digest = SHA256.hash(data: Data(key.utf8))
        let name = digest.map { String(format: "%02x", $0) }.joined() + ".json"
        return try cacheDirectory().appendingPathComponent(name, isDirectory: false)
    }

    public static func load(cacheKey: String) -> CachedEntry? {
        guard let fileURL = try? cacheFileURL(forCacheKey: cacheKey),
              let data = try? Data(contentsOf: fileURL) else {
            return nil
        }
        return try? JSONDecoder().decode(CachedEntry.self, from: data)
    }

    public static func store(_ entry: CachedEntry, cacheKey: String) {
        guard let fileURL = try? cacheFileURL(forCacheKey: cacheKey),
              let data = try? JSONEncoder().encode(entry) else {
            return
        }
        do {
            try data.write(to: fileURL, options: .atomic)
            try FileManager.default.setAttributes(
                [.posixPermissions: 0o600],
                ofItemAtPath: fileURL.path
            )
        } catch {
            AppLogger.scanner.error("Failed to write Smart Cleanup cache entry: \(error.localizedDescription, privacy: .public)")
        }
    }

    @discardableResult
    public static func clearCache() -> Bool {
        guard let dir = try? cacheDirectory() else { return false }
        do {
            try FileManager.default.removeItem(at: dir)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            return true
        } catch {
            return false
        }
    }

    public static func pruneCache(maxAgeDays: Int = 30) {
        guard let dir = try? cacheDirectory() else { return }
        let cutoff = Date().addingTimeInterval(-Double(maxAgeDays * 24 * 3600))
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: .skipsHiddenFiles
        ) else { return }

        for file in files {
            if let values = try? file.resourceValues(forKeys: [.contentModificationDateKey]),
               let mdate = values.contentModificationDate,
               mdate < cutoff {
                try? FileManager.default.removeItem(at: file)
            }
        }
    }
}
