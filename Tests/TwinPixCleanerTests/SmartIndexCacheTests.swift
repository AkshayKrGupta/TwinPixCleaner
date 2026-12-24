import Foundation
import Testing
@testable import TwinPixCleaner

@Suite("SmartIndexCache Tests")
struct SmartIndexCacheTests {

    @Test("Round-trip store, load, version invalidation, and clearCache")
    func testCacheRoundTripAndClear() throws {
        let tempBase = FileManager.default.temporaryDirectory
            .appendingPathComponent("TwinPixSmartCacheTest_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempBase, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempBase) }

        let contentKey = "test-smart-\(UUID().uuidString)"
        let keyV1 = SmartIndexCache.fullCacheKey(contentKey: contentKey, version: 1)
        let keyV2 = SmartIndexCache.fullCacheKey(contentKey: contentKey, version: 2)

        let entry = SmartIndexCache.CachedEntry(
            fileSize: 4_200_000,
            creationDate: Date(timeIntervalSince1970: 1_700_000_000),
            sharpnessScore: 0.015,
            faceSummary: FaceSummary(
                faceCount: 1,
                captureQuality: 0.81,
                isPassportHeadshot: true,
                primaryFaceRect: NormalizedRect(x: 0.3, y: 0.4, width: 0.3, height: 0.3)
            ),
            matches: [
                BucketMatch(bucket: .idPhoto, confidence: 0.85, subtype: .idCard, signals: ["card_rect", "id_keywords"])
            ]
        )

        SmartIndexCache.store(entry, cacheKey: keyV1, baseDirectory: tempBase)
        let loaded = SmartIndexCache.load(cacheKey: keyV1, baseDirectory: tempBase)
        #expect(loaded == entry)

        // Different classifier version misses the cache cleanly
        #expect(SmartIndexCache.load(cacheKey: keyV2, baseDirectory: tempBase) == nil)

        // File permissions are restricted to owner read/write (0o600)
        if let fileURL = try? SmartIndexCache.cacheFileURL(forCacheKey: keyV1, baseDirectory: tempBase),
           let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
           let perms = attrs[.posixPermissions] as? NSNumber {
            #expect((perms.intValue & 0o777) == 0o600)
        }

        let cleared = SmartIndexCache.clearCache(baseDirectory: tempBase)
        #expect(cleared)
        #expect(SmartIndexCache.load(cacheKey: keyV1, baseDirectory: tempBase) == nil)
    }
}
