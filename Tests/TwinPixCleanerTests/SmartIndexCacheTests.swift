import Foundation
import Testing
@testable import TwinPixCleaner

@Suite("SmartIndexCache Tests")
struct SmartIndexCacheTests {

    @Test("Round-trip store, load, version invalidation, and clearCache")
    func testCacheRoundTripAndClear() {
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
                BucketMatch(bucket: .idPhoto, confidence: 0.8, subtype: .passportHeadshot, signals: ["centered_headshot"])
            ]
        )

        SmartIndexCache.store(entry, cacheKey: keyV1)
        let loaded = SmartIndexCache.load(cacheKey: keyV1)
        #expect(loaded == entry)

        // Different classifier version misses the cache cleanly
        #expect(SmartIndexCache.load(cacheKey: keyV2) == nil)

        // File permissions are restricted to owner read/write (0o600)
        if let fileURL = try? SmartIndexCache.cacheFileURL(forCacheKey: keyV1),
           let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
           let perms = attrs[.posixPermissions] as? NSNumber {
            #expect((perms.intValue & 0o777) == 0o600)
        }

        let cleared = SmartIndexCache.clearCache()
        #expect(cleared)
        #expect(SmartIndexCache.load(cacheKey: keyV1) == nil)
    }
}
