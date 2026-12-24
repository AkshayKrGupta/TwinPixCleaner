import Foundation
import Photos
import ImageIO

/// Orchestrates single-pass Smart Cleanup scanning for both folders and Apple Photos.
/// Decodes each photo once (≤1024px) to classify buckets, measure blur, and summarize faces.
@MainActor
struct SmartLibraryScanner {

    static let maxConcurrentAnalyses = 4

    private struct Candidate: Sendable {
        let url: URL
        let localIdentifier: String?
        let name: String
        let modificationDate: Date?
        let creationDate: Date?
        let fileSize: Int64
        let isScreenshotMetadata: Bool
        let isPNG: Bool
    }

    func scanFolder(
        directory: URL,
        onProgress: @MainActor @Sendable @escaping (Double, String) -> Void
    ) async throws -> SmartCleanupIndex {
        onProgress(0.0, "Scanning folder…")
        let files = try FileScanner.scan(directory: directory)
        if files.isEmpty {
            onProgress(1.0, "Complete")
            return SmartCleanupIndex(photos: [], skippedSummary: SkippedSummary(), source: .folder(directory))
        }

        // Defer disk header/EXIF reads to background worker tasks so large folders start showing progress immediately.
        let candidates = files.map { url in
            Candidate(
                url: url,
                localIdentifier: nil,
                name: url.lastPathComponent,
                modificationDate: nil,
                creationDate: nil,
                fileSize: 0,
                isScreenshotMetadata: StillImageEligibility.isScreenshotFile(url),
                isPNG: url.pathExtension.lowercased() == "png"
            )
        }

        return await runCandidates(
            candidates,
            initialSkipped: SkippedSummary(),
            source: .folder(directory),
            onProgress: onProgress
        )
    }

    func scanPhotosLibrary(
        onProgress: @MainActor @Sendable @escaping (Double, String) -> Void
    ) async -> SmartCleanupIndex {
        onProgress(0.0, "Requesting Photo Library Access...")
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        guard status == .authorized || status == .limited else {
            onProgress(1.0, "Access Denied")
            return SmartCleanupIndex(photos: [], skippedSummary: SkippedSummary(), source: .photosLibrary)
        }

        onProgress(0.05, "Fetching assets...")
        let fetchOptions = PHFetchOptions()
        fetchOptions.includeHiddenAssets = false
        let assets = PHAsset.fetchAssets(with: .image, options: fetchOptions)
        let total = assets.count
        if total == 0 {
            onProgress(1.0, "Complete")
            return SmartCleanupIndex(photos: [], skippedSummary: SkippedSummary(), source: .photosLibrary)
        }

        var candidates: [Candidate] = []
        candidates.reserveCapacity(total)
        var skippedSummary = SkippedSummary()

        for i in 0..<total {
            guard !Task.isCancelled else {
                return SmartCleanupIndex(photos: [], skippedSummary: skippedSummary, source: .photosLibrary)
            }
            let asset = assets.object(at: i)
            let photoResource = PHAssetResource.assetResources(for: asset).first(where: { $0.type == .photo })

            guard StillImageEligibility.isComparableStillPhotoAsset(asset, resource: photoResource) else {
                skippedSummary.add(
                    name: photoResource?.originalFilename ?? "Asset \(i + 1)",
                    detail: PhotosAssetURL.build(for: asset.localIdentifier).absoluteString,
                    reason: .unsupportedFormat
                )
                continue
            }

            let fileSize = (photoResource?.value(forKey: "fileSize") as? NSNumber)?.int64Value ?? 0
            let uti = photoResource?.uniformTypeIdentifier.lowercased() ?? ""
            candidates.append(
                Candidate(
                    url: PhotosAssetURL.build(for: asset.localIdentifier),
                    localIdentifier: asset.localIdentifier,
                    name: photoResource?.originalFilename ?? "Photo \(i + 1)",
                    modificationDate: asset.modificationDate,
                    creationDate: asset.creationDate,
                    fileSize: fileSize,
                    isScreenshotMetadata: StillImageEligibility.isScreenshotPhotoAsset(asset),
                    isPNG: uti.contains("png")
                )
            )

            if i % 100 == 0 {
                onProgress(0.05 + (Double(i) / Double(total)) * 0.05, "Preparing: \(i)/\(total)")
                await Task.yield()
            }
        }

        return await runCandidates(
            candidates,
            initialSkipped: skippedSummary,
            source: .photosLibrary,
            onProgress: onProgress
        )
    }

    private func runCandidates(
        _ candidates: [Candidate],
        initialSkipped: SkippedSummary,
        source: SmartCleanupSource,
        onProgress: @MainActor @Sendable @escaping (Double, String) -> Void
    ) async -> SmartCleanupIndex {
        let total = candidates.count
        guard total > 0 else {
            onProgress(1.0, "Complete")
            return SmartCleanupIndex(photos: [], skippedSummary: initialSkipped, source: source)
        }

        let limit = min(Self.maxConcurrentAnalyses, max(1, ProcessInfo.processInfo.activeProcessorCount))
        let counter = SmartScanCounter()
        var results: [IndexedPhoto?] = Array(repeating: nil, count: total)
        var skippedSummary = initialSkipped

        await withTaskGroup(of: (Int, IndexedPhoto?).self) { group in
            var nextIndex = 0
            var inFlight = 0

            func enqueueAvailable() {
                while inFlight < limit && nextIndex < total && !Task.isCancelled {
                    let index = nextIndex
                    let candidate = candidates[index]
                    nextIndex += 1
                    inFlight += 1
                    group.addTask {
                        let photo = Self.analyzeCandidate(candidate)
                        return (index, photo)
                    }
                }
            }

            enqueueAvailable()
            for await (index, photo) in group {
                inFlight -= 1
                if let photo {
                    results[index] = photo
                } else {
                    let c = candidates[index]
                    let reason: SkipReason = c.localIdentifier != nil ? .inCloudOnly : .unreadableFile
                    skippedSummary.add(name: c.name, detail: c.url.absoluteString, reason: reason)
                }

                let done = counter.increment()
                if done == total || done % 5 == 0 {
                    let fraction = 0.10 + (Double(done) / Double(total)) * 0.90
                    onProgress(fraction, "Analyzing: \(candidates[index].name)")
                }
                enqueueAvailable()
            }
        }

        onProgress(1.0, "Complete")
        return SmartCleanupIndex(
            photos: results.compactMap { $0 },
            skippedSummary: skippedSummary,
            source: source
        )
    }

    nonisolated private static func analyzeCandidate(_ candidate: Candidate) -> IndexedPhoto? {
        autoreleasepool {
            let contentKey: String
            if let localID = candidate.localIdentifier {
                contentKey = FeaturePrintEngine.contentKey(
                    photoLocalIdentifier: localID,
                    modificationDate: candidate.modificationDate
                )
            } else {
                contentKey = FeaturePrintEngine.contentKey(forFileURL: candidate.url)
                    ?? "\(candidate.url.path)|\(candidate.fileSize)"
            }
            let cacheKey = SmartIndexCache.fullCacheKey(contentKey: contentKey)

            if let cached = SmartIndexCache.load(cacheKey: cacheKey) {
                return IndexedPhoto(
                    url: candidate.url,
                    fileSize: cached.fileSize,
                    creationDate: cached.creationDate,
                    sharpnessScore: cached.sharpnessScore,
                    faceSummary: cached.faceSummary,
                    matches: cached.matches
                )
            }

            let fileSize: Int64
            let creationDate: Date?
            let hasCameraEXIF: Bool
            if candidate.localIdentifier != nil {
                fileSize = candidate.fileSize
                creationDate = candidate.creationDate
                hasCameraEXIF = !candidate.isScreenshotMetadata
            } else {
                let quality = ImageQualityEvaluator.evaluate(url: candidate.url)
                fileSize = quality.fileSize
                creationDate = quality.creationDate
                hasCameraEXIF = quality.hasExif
            }

            guard let cgImage = FaceQualityAnalyzer.decodeThumbnail(
                for: candidate.url,
                maxPixel: SmartIndexCache.maxDecodePixelSize
            ) else {
                return nil
            }

            let analysis = PhotoClassifier.analyze(
                cgImage: cgImage,
                isScreenshotMetadata: candidate.isScreenshotMetadata,
                hasCameraEXIF: hasCameraEXIF,
                isPNG: candidate.isPNG,
                fileSize: fileSize
            )

            let entry = SmartIndexCache.CachedEntry(
                fileSize: fileSize,
                creationDate: creationDate,
                sharpnessScore: analysis.sharpnessScore,
                faceSummary: analysis.faceSummary,
                matches: analysis.matches
            )
            SmartIndexCache.store(entry, cacheKey: cacheKey)

            return IndexedPhoto(
                url: candidate.url,
                fileSize: fileSize,
                creationDate: creationDate,
                sharpnessScore: analysis.sharpnessScore,
                faceSummary: analysis.faceSummary,
                matches: analysis.matches
            )
        }
    }
}

private final class SmartScanCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func increment() -> Int {
        lock.lock()
        defer { lock.unlock() }
        value += 1
        return value
    }
}
