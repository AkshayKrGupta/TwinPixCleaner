import SwiftUI
import Photos

// Synthesized Equatable: DuplicateGroup is itself Equatable, so `.results` compares the
// actual groups instead of always reporting equal regardless of content.
enum AppState: Equatable {
    case idle
    case scanning(ScanKind)
    case results([DuplicateGroup])
    case smartCleanupResults
}

enum ScanMode: String, CaseIterable, Identifiable {
    case exact = "Exact Match"
    case similar = "Visual Similarity"
    var id: String { rawValue }
}

@MainActor
class AppViewModel: ObservableObject {
    @Published var state: AppState = .idle
    @Published var selectedFiles: Set<URL> = []
    @Published var scanProgress: Double = 0.0
    @Published var currentFile: String = ""
    @Published var appError: AppError?
    
    @Published var scanMode: ScanMode = .exact
    @Published var scanKind: ScanKind = .duplicates
    @Published var smartCleanupViewModel: SmartCleanupViewModel?
    @Published var showUserGuide: Bool = false
    @Published var lastScanSkippedCount: Int = 0
    @Published var lastScanSkippedSummary: SkippedSummary = SkippedSummary()
    @Published var showSkippedFilesSheet: Bool = false
    
    let quickLookCoordinator = QuickLookCoordinator()

    enum DeletionOrigin {
        case duplicateGroup(hash: String, fileSize: Int64, allGroupURLs: [URL])
        case smartCleanup(photo: IndexedPhoto)
    }

    struct DeletedFileRecord {
        let originalURL: URL
        let trashedURL: URL
        let origin: DeletionOrigin
    }

    var isScanning: Bool {
        if case .scanning = state { return true }
        return false
    }
    @Published var deletionHistory: [DeletedFileRecord] = []
    @Published var showUndoToast: Bool = false
    @Published var lastDeletionCount: Int = 0
    @Published var lastDeletionWasPhotos: Bool = false
    @Published var isSelectingAllDuplicates: Bool = false

    private var scanTask: Task<Void, Never>?
    private var selectionTask: Task<Void, Never>?
    private var undoToastDismissTask: Task<Void, Never>?
    private var metadataCache: [URL: String] = [:]
    private var qualityCache: [URL: ImageQualityInfo] = [:]
    private var faceQualityEvaluatedURLs: Set<URL> = []

    init() {
        Task.detached(priority: .background) {
            FeaturePrintEngine.pruneCache()
            SmartIndexCache.pruneCache()
        }
    }
    
    func startScanning(directory: URL) {
        if scanKind == .smartCleanup {
            startSmartCleanupScan(directory: directory)
            return
        }
        cancelSelectionTask()
        state = .scanning(.duplicates)
        selectedFiles.removeAll()
        smartCleanupViewModel = nil
        scanProgress = 0.0
        currentFile = ""
        appError = nil
        lastScanSkippedCount = 0
        lastScanSkippedSummary = SkippedSummary()

        let mode = scanMode

        scanTask = Task { @MainActor in
            let progressHandler: @MainActor @Sendable (Double, String) -> Void = { progress, file in
                self.scanProgress = progress
                self.currentFile = file
            }

            let scanner: any ImageScanner = mode == .exact ? DuplicateDetector() : SimilarityDetector()

            do {
                let result = try await scanner.scan(in: directory, onProgress: progressHandler)
                if !Task.isCancelled {
                    self.state = .results(result.groups)
                    self.lastScanSkippedCount = result.skippedCount
                    self.lastScanSkippedSummary = result.skippedSummary
                }
            } catch {
                if !Task.isCancelled {
                    self.appError = (error as? AppError) ?? .unknown(error.localizedDescription)
                    self.state = .idle
                }
            }
        }
    }
    
    func startPhotosScanning() {
        if scanKind == .smartCleanup {
            startPhotosSmartCleanupScan()
            return
        }
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if status == .restricted || status == .denied {
            self.appError = .unknown("Apple Photos access denied. Please run the compiled TwinPixCleaner.app bundle instead of 'swift run', and ensure permission is granted in System Settings.")
            return
        }
        
        cancelSelectionTask()
        state = .scanning(.duplicates)
        selectedFiles.removeAll()
        smartCleanupViewModel = nil
        scanProgress = 0.0
        currentFile = ""
        appError = nil
        lastScanSkippedCount = 0
        lastScanSkippedSummary = SkippedSummary()

        let mode = scanMode

        scanTask = Task { @MainActor in
            let progressHandler: @MainActor @Sendable (Double, String) -> Void = { progress, file in
                self.scanProgress = progress
                self.currentFile = file
            }

            let scanner: any ImageScanner = PhotoLibraryScanner(mode: mode)

            // For photos, the directory URL doesn't matter
            let dummyURL = URL(string: "photos://library")!

            do {
                let result = try await scanner.scan(in: dummyURL, onProgress: progressHandler)
                if !Task.isCancelled {
                    // If it returns empty but we have an error (e.g. prompt was just denied)
                    let finalStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
                    if finalStatus == .restricted || finalStatus == .denied {
                        self.appError = .unknown("Apple Photos access was denied. Please run the compiled TwinPixCleaner.app bundle and grant permission.")
                        self.state = .idle
                    } else {
                        self.state = .results(result.groups)
                        self.lastScanSkippedCount = result.skippedCount
                        self.lastScanSkippedSummary = result.skippedSummary
                    }
                }
            } catch {
                if !Task.isCancelled {
                    self.appError = (error as? AppError) ?? .unknown(error.localizedDescription)
                    self.state = .idle
                }
            }
        }
    }
    
    func startSmartCleanupScan(directory: URL) {
        cancelSelectionTask()
        state = .scanning(.smartCleanup)
        selectedFiles.removeAll()
        smartCleanupViewModel = nil
        scanProgress = 0.0
        currentFile = ""
        appError = nil
        lastScanSkippedCount = 0
        lastScanSkippedSummary = SkippedSummary()

        scanTask = Task { @MainActor in
            let progressHandler: @MainActor @Sendable (Double, String) -> Void = { progress, file in
                self.scanProgress = progress
                self.currentFile = file
            }

            do {
                let scanner = SmartLibraryScanner()
                let index = try await scanner.scanFolder(directory: directory, onProgress: progressHandler)
                if !Task.isCancelled {
                    self.smartCleanupViewModel = SmartCleanupViewModel(index: index)
                    self.lastScanSkippedCount = index.skippedSummary.totalCount
                    self.lastScanSkippedSummary = index.skippedSummary
                    self.state = .smartCleanupResults
                }
            } catch {
                if !Task.isCancelled {
                    self.appError = (error as? AppError) ?? .unknown(error.localizedDescription)
                    self.state = .idle
                }
            }
        }
    }

    func startPhotosSmartCleanupScan() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if status == .restricted || status == .denied {
            self.appError = .unknown("Apple Photos access denied. Please run the compiled TwinPixCleaner.app bundle instead of 'swift run', and ensure permission is granted in System Settings.")
            return
        }

        cancelSelectionTask()
        state = .scanning(.smartCleanup)
        selectedFiles.removeAll()
        smartCleanupViewModel = nil
        scanProgress = 0.0
        currentFile = ""
        appError = nil
        lastScanSkippedCount = 0
        lastScanSkippedSummary = SkippedSummary()

        scanTask = Task { @MainActor in
            let progressHandler: @MainActor @Sendable (Double, String) -> Void = { progress, file in
                self.scanProgress = progress
                self.currentFile = file
            }

            let scanner = SmartLibraryScanner()
            let index = await scanner.scanPhotosLibrary(onProgress: progressHandler)
            if !Task.isCancelled {
                let finalStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
                if finalStatus == .restricted || finalStatus == .denied {
                    self.appError = .unknown("Apple Photos access was denied. Please run the compiled TwinPixCleaner.app bundle and grant permission.")
                    self.state = .idle
                } else {
                    self.smartCleanupViewModel = SmartCleanupViewModel(index: index)
                    self.lastScanSkippedCount = index.skippedSummary.totalCount
                    self.lastScanSkippedSummary = index.skippedSummary
                    self.state = .smartCleanupResults
                }
            }
        }
    }

    func cancelScanning() {
        scanTask?.cancel()
        scanTask = nil
        // No appError here: cancelling is a routine, user-initiated action, not a failure —
        // popping the generic "Error" alert for it would be misleading.
        state = .idle
    }
    
    func reset() {
        cancelSelectionTask()
        undoToastDismissTask?.cancel()
        showUndoToast = false
        lastDeletionCount = 0
        lastDeletionWasPhotos = false
        deletionHistory.removeAll()
        state = .idle
        selectedFiles.removeAll()
        smartCleanupViewModel = nil
        lastScanSkippedCount = 0
        lastScanSkippedSummary = SkippedSummary()
        showSkippedFilesSheet = false
        metadataCache.removeAll()
        qualityCache.removeAll()
        faceQualityEvaluatedURLs.removeAll()
    }
    
    /// Selects all files in a group except the given one (the one to keep).
    func keepOnly(_ url: URL, in group: DuplicateGroup) {
        for fileURL in group.fileURLs where fileURL != url {
            selectedFiles.insert(fileURL)
        }
        selectedFiles.remove(url)
    }
    
    /// Selects all duplicates in a group except the highest quality copy.
    /// For visually similar/burst groups, runs face capture quality evaluation off the main thread
    /// if not yet cached so per-set selection matches global selection.
    func selectAllDuplicates(in group: DuplicateGroup) {
        guard group.fileURLs.count > 1 else { return }
        let needsFace = group.isVisualMatch && group.fileURLs.contains { !faceQualityEvaluatedURLs.contains($0) }
        if needsFace {
            selectAllDuplicatesAcrossAllGroups(only: [group])
            return
        }
        guard let bestURL = findHighestQualityURL(in: group.fileURLs, considerFaceQuality: group.isVisualMatch) else { return }
        keepOnly(bestURL, in: group)
    }

    /// Selects lower-quality duplicates across every duplicate set (or a filtered subset)
    /// using the exact same quality ranking as `selectAllDuplicates(in:)`. Evaluates uncached
    /// items (and face capture quality for visually similar / burst groups) off the main thread
    /// so large Apple Photos or folder scans keep the UI responsive.
    func selectAllDuplicatesAcrossAllGroups(only subset: [DuplicateGroup]? = nil) {
        guard case .results(let groups) = state else { return }
        let targetGroups = (subset ?? groups).filter { $0.fileURLs.count > 1 }
        guard !targetGroups.isEmpty else { return }

        cancelSelectionTask()

        var seenHeader = Set<URL>()
        let uncachedURLs = targetGroups
            .flatMap(\.fileURLs)
            .filter { qualityCache[$0] == nil && seenHeader.insert($0).inserted }

        var seenFace = Set<URL>()
        let needsFaceURLs = targetGroups
            .filter(\.isVisualMatch)
            .flatMap(\.fileURLs)
            .filter { !faceQualityEvaluatedURLs.contains($0) && seenFace.insert($0).inserted }

        if uncachedURLs.isEmpty && needsFaceURLs.isEmpty {
            applyBestQualitySelection(for: targetGroups)
            return
        }

        let targetIDs = Set(targetGroups.map(\.id))
        isSelectingAllDuplicates = true
        selectionTask = Task { @MainActor [weak self] in
            let evaluated = await Self.evaluateQualityBatch(
                headerURLs: uncachedURLs,
                faceURLs: needsFaceURLs
            )

            guard let self, !Task.isCancelled else { return }
            for (url, info) in evaluated.headers {
                self.qualityCache[url] = info
            }
            for (url, quality) in evaluated.faces {
                self.faceQualityEvaluatedURLs.insert(url)
                let base = self.qualityCache[url] ?? ImageQualityEvaluator.evaluate(url: url)
                self.qualityCache[url] = base.withFaceCaptureQuality(quality)
            }
            if case .results(let currentGroups) = self.state {
                let matching = currentGroups.filter { targetIDs.contains($0.id) && $0.fileURLs.count > 1 }
                self.applyBestQualitySelection(for: matching)
            }
            self.isSelectingAllDuplicates = false
            self.selectionTask = nil
        }
    }

    nonisolated private static func evaluateQualityBatch(
        headerURLs: [URL],
        faceURLs: [URL]
    ) async -> (headers: [URL: ImageQualityInfo], faces: [URL: Float?]) {
        var headers: [URL: ImageQualityInfo] = [:]
        headers.reserveCapacity(headerURLs.count)
        for (index, url) in headerURLs.enumerated() {
            if Task.isCancelled { break }
            headers[url] = ImageQualityEvaluator.evaluate(url: url)
            if index % 20 == 0 { await Task.yield() }
        }

        var faces: [URL: Float?] = [:]
        faces.reserveCapacity(faceURLs.count)
        for (index, url) in faceURLs.enumerated() {
            if Task.isCancelled { break }
            faces[url] = ImageQualityEvaluator.evaluateFaceQuality(url: url)
            if index % 5 == 0 { await Task.yield() }
        }
        return (headers, faces)
    }

    private func cancelSelectionTask() {
        selectionTask?.cancel()
        selectionTask = nil
        isSelectingAllDuplicates = false
    }

    private func applyBestQualitySelection(for groups: [DuplicateGroup]) {
        var nextSelection = selectedFiles
        var bestURLs: Set<URL> = []
        for group in groups where group.fileURLs.count > 1 {
            guard let bestURL = findHighestQualityURL(in: group.fileURLs, considerFaceQuality: group.isVisualMatch) else { continue }
            bestURLs.insert(bestURL)
            for fileURL in group.fileURLs where fileURL != bestURL {
                nextSelection.insert(fileURL)
            }
        }
        nextSelection.subtract(bestURLs)
        selectedFiles = nextSelection
    }

    func getQualityInfo(for url: URL) -> ImageQualityInfo {
        if let cached = qualityCache[url] { return cached }
        let quality = ImageQualityEvaluator.evaluate(url: url)
        qualityCache[url] = quality
        return quality
    }

    func findHighestQualityURL(in urls: [URL], considerFaceQuality: Bool = false) -> URL? {
        guard !urls.isEmpty else { return nil }
        guard urls.count > 1 else { return urls.first }
        let infos = urls.map { getQualityInfo(for: $0) }
        return ImageQualityEvaluator.bestQualityURL(in: infos, considerFaceQuality: considerFaceQuality)
    }
    
    func toggleSelection(for url: URL) {
        if selectedFiles.contains(url) {
            selectedFiles.remove(url)
        } else {
            selectedFiles.insert(url)
        }
    }
    
    func deleteSelectedFiles() {
        cancelSelectionTask()
        guard case .results(var groups) = state else { return }

        NSApplication.shared.keyWindow?.makeFirstResponder(nil)

        let urlsToDelete = Array(selectedFiles)
        guard !urlsToDelete.isEmpty else { return }

        var deletedCount = 0
        var failedDeletions: [String] = []
        var deletedAnyPhotos = false

        do {
            let results = try FileDeleter.deleteFiles(at: urlsToDelete)

            for url in urlsToDelete {
                if let trashedURL = results[url] {
                    if url.scheme == "photos" {
                        deletedAnyPhotos = true
                    } else {
                        let matchingGroup = groups.first { $0.fileURLs.contains(url) }
                        deletionHistory.append(DeletedFileRecord(
                            originalURL: url,
                            trashedURL: trashedURL,
                            origin: .duplicateGroup(
                                hash: matchingGroup?.hash ?? "",
                                fileSize: matchingGroup?.fileSize ?? 0,
                                allGroupURLs: matchingGroup?.fileURLs ?? [url]
                            )
                        ))
                    }
                    deletedCount += 1
                } else {
                    failedDeletions.append(url.lastPathComponent)
                }
            }
        } catch {
            appError = .multipleDeletionsFailed([error.localizedDescription])
            return // Stop if batch completely fails
        }

        if !failedDeletions.isEmpty {
            appError = .multipleDeletionsFailed(failedDeletions)
        }

        groups = groups.compactMap { group in
            let remainingURLs = group.fileURLs.filter { !selectedFiles.contains($0) }
            if remainingURLs.count > 1 {
                return DuplicateGroup(hash: group.hash, fileSize: group.fileSize, fileURLs: remainingURLs)
            }
            return nil
        }

        selectedFiles.removeAll()
        state = .results(groups)
        presentUndoToast(count: deletedCount, isPhotos: deletedAnyPhotos)
    }

    func deleteFile(url: URL, in group: DuplicateGroup) {
        cancelSelectionTask()
        guard case .results(var groups) = state else { return }

        NSApplication.shared.keyWindow?.makeFirstResponder(nil)

        do {
            let trashedURL = try FileDeleter.deleteFile(at: url)
            let isPhotos = url.scheme == "photos"
            if !isPhotos {
                deletionHistory.append(DeletedFileRecord(
                    originalURL: url,
                    trashedURL: trashedURL,
                    origin: .duplicateGroup(
                        hash: group.hash,
                        fileSize: group.fileSize,
                        allGroupURLs: group.fileURLs
                    )
                ))
            }

            if let index = groups.firstIndex(where: { $0.id == group.id || $0.fileURLs.contains(url) }) {
                let updatedURLs = groups[index].fileURLs.filter { $0 != url }

                if updatedURLs.count > 1 {
                    let updatedGroup = DuplicateGroup(
                        hash: groups[index].hash,
                        fileSize: groups[index].fileSize,
                        fileURLs: updatedURLs
                    )
                    groups[index] = updatedGroup
                } else {
                    groups.remove(at: index)
                }
            }

            selectedFiles.remove(url)
            state = .results(groups)
            presentUndoToast(count: 1, isPhotos: isPhotos)
        } catch {
            appError = .deletionFailed(url, error.localizedDescription)
        }
    }

    /// Shows the "Moved to Trash · Undo" toast for a few seconds after a deletion.
    /// If a toast is already showing, the new count is added to it (rather than replacing it)
    /// so Undo still restores everything deleted while the toast has been visible.
    private func presentUndoToast(count: Int, isPhotos: Bool = false) {
        guard count > 0 else { return }
        lastDeletionCount = (showUndoToast && lastDeletionWasPhotos == isPhotos) ? lastDeletionCount + count : count
        lastDeletionWasPhotos = isPhotos
        showUndoToast = true
        undoToastDismissTask?.cancel()
        undoToastDismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard let self, !Task.isCancelled else { return }
            self.showUndoToast = false
        }
    }

    /// Undoes every file from the deletion that triggered the current undo toast.
    func undoLastBatch() {
        undoToastDismissTask?.cancel()
        showUndoToast = false
        let count = min(lastDeletionCount, deletionHistory.count)
        for _ in 0..<count {
            undoLastDeletion()
        }
    }
    
    func deleteSmartCleanupURLs(_ urls: [URL]) {
        guard case .smartCleanupResults = state, let smartVM = smartCleanupViewModel else { return }
        guard !urls.isEmpty else { return }

        NSApplication.shared.keyWindow?.makeFirstResponder(nil)

        var deletedURLs: Set<URL> = []
        var failedDeletions: [String] = []
        var deletedAnyPhotos = false

        do {
            let results = try FileDeleter.deleteFiles(at: urls)
            for url in urls {
                if let trashedURL = results[url] {
                    if url.scheme == "photos" {
                        deletedAnyPhotos = true
                    } else if let photo = smartVM.photo(for: url) {
                        deletionHistory.append(DeletedFileRecord(
                            originalURL: url,
                            trashedURL: trashedURL,
                            origin: .smartCleanup(photo: photo)
                        ))
                    }
                    deletedURLs.insert(url)
                } else {
                    failedDeletions.append(url.lastPathComponent)
                }
            }
        } catch {
            appError = .multipleDeletionsFailed([error.localizedDescription])
            return
        }

        if !failedDeletions.isEmpty {
            appError = .multipleDeletionsFailed(failedDeletions)
        }

        smartVM.removeDeleted(urls: deletedURLs)
        presentUndoToast(count: deletedURLs.count, isPhotos: deletedAnyPhotos)
    }

    /// Undo the last deletion (⌘Z support)
    func undoLastDeletion() {
        cancelSelectionTask()
        guard let record = deletionHistory.popLast() else { return }

        // A manual step-by-step undo invalidates the toast's "undo this whole batch" count.
        if showUndoToast {
            undoToastDismissTask?.cancel()
            showUndoToast = false
        }

        do {
            try FileDeleter.restoreFile(from: record.trashedURL, to: record.originalURL)

            switch record.origin {
            case .smartCleanup(let photo):
                smartCleanupViewModel?.restorePhoto(photo)

            case .duplicateGroup(let groupHash, let groupFileSize, let allGroupURLs):
                guard case .results(var groups) = state else { return }
                if let index = groups.firstIndex(where: { $0.hash == groupHash }) {
                    var updatedURLs = groups[index].fileURLs
                    if !updatedURLs.contains(record.originalURL) {
                        updatedURLs.append(record.originalURL)
                    }
                    groups[index] = DuplicateGroup(
                        hash: groups[index].hash,
                        fileSize: groups[index].fileSize,
                        fileURLs: updatedURLs
                    )
                } else {
                    var restoredURLs = allGroupURLs.filter { url in
                        if url == record.originalURL { return true }
                        return !deletionHistory.contains(where: { $0.originalURL == url })
                    }
                    if !restoredURLs.contains(record.originalURL) {
                        restoredURLs.append(record.originalURL)
                    }
                    groups.append(DuplicateGroup(
                        hash: groupHash,
                        fileSize: groupFileSize,
                        fileURLs: restoredURLs
                    ))
                }
                state = .results(groups)
            }
        } catch {
            appError = .restorationFailed(record.originalURL, error.localizedDescription)
        }
    }
    
    var canUndo: Bool {
        !deletionHistory.isEmpty
    }
    
    /// Quick Look: toggle preview for selected/all images
    func toggleQuickLook(for urls: [URL], at index: Int = 0) {
        quickLookCoordinator.toggle(urls: urls, at: index)
    }
    
    /// Metadata is read from disk/PhotoKit and is otherwise recomputed on every view-body
    /// re-evaluation (e.g. every selection change) since callers use this as a plain
    /// computed value — cache it per URL, since it doesn't change within a scan session.
    func getFileMetadata(url: URL) -> String {
        if let cached = metadataCache[url] { return cached }
        let info = computeFileMetadata(url: url)
        metadataCache[url] = info
        return info
    }

    private func computeFileMetadata(url: URL) -> String {
        if url.scheme == "photos" {
            guard let asset = PhotosAssetURL.asset(from: url) else { return "Unknown Asset" }


            let resources = PHAssetResource.assetResources(for: asset)
            let photoResource = resources.first { $0.type == .photo }
            let filename = photoResource?.originalFilename ?? "Photo Asset"
            
            var info = "Name: \(filename)"
            
            if let creationDate = asset.creationDate {
                let formatter = DateFormatter()
                formatter.dateStyle = .medium
                formatter.timeStyle = .short
                info += "\nCreated: \(formatter.string(from: creationDate))"
            }
            
            info += "\nDimensions: \(asset.pixelWidth) x \(asset.pixelHeight)"
            
            if let size = (photoResource?.value(forKey: "fileSize") as? NSNumber)?.int64Value, size > 0 {
                info += "\nSize: \(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))"
            }
            
            return info
        }
        
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            var info = "Name: \(url.lastPathComponent)\nPath: \(url.path)"
            
            if let creationDate = attributes[.creationDate] as? Date {
                let formatter = DateFormatter()
                formatter.dateStyle = .medium
                formatter.timeStyle = .short
                info += "\nCreated: \(formatter.string(from: creationDate))"
            }
            
            let quality = getQualityInfo(for: url)
            if quality.pixelWidth > 0 && quality.pixelHeight > 0 {
                info += "\nDimensions: \(quality.pixelWidth) x \(quality.pixelHeight)"
            }

            if let size = attributes[.size] as? Int64 {
                info += "\nSize: \(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))"
            }
            
            return info
        } catch {
            return "Path: \(url.path)"
        }
    }
}
