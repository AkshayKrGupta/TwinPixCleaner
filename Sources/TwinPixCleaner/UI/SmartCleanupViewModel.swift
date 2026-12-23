import Foundation
import Combine

/// Sort options for the Smart Cleanup photo grid.
public enum SmartSortOption: String, CaseIterable, Identifiable, Sendable {
    case largestFirst = "Largest First"
    case smallestFirst = "Smallest First"
    case newestFirst = "Newest First"
    case oldestFirst = "Oldest First"
    case nameAsc = "Name (A–Z)"

    public var id: String { rawValue }
}

/// Manages filter, sort, selection, and live stats state for Smart Cleanup results.
@MainActor
final class SmartCleanupViewModel: ObservableObject {
    @Published private(set) var index: SmartCleanupIndex
    @Published var selectedBuckets: Set<CleanupBucket> = []
    @Published var peopleFilter: PeopleFilter = .all
    @Published var filterCriteria: PhotoFilterCriteria = PhotoFilterCriteria()
    @Published var searchQuery: String = ""
    @Published var sortOption: SmartSortOption = .largestFirst
    @Published var selectedFiles: Set<URL> = []

    /// Confirmation threshold for bulk deletion without an ID photo.
    static let bulkDeleteConfirmationThreshold = 20

    init(index: SmartCleanupIndex) {
        self.index = index
    }

    // MARK: - Derived lists & counts

    var filteredPhotos: [IndexedPhoto] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matches = index.photos.filter { photo in
            if !selectedBuckets.isEmpty && photo.buckets.isDisjoint(with: selectedBuckets) {
                return false
            }
            if !peopleFilter.matches(faceSummary: photo.faceSummary) {
                return false
            }
            if !filterCriteria.matches(fileSize: photo.fileSize, creationDate: photo.creationDate) {
                return false
            }
            if !query.isEmpty && !photo.url.lastPathComponent.lowercased().contains(query) {
                return false
            }
            return true
        }
        return sort(matches)
    }

    var totalFilteredBytes: Int64 {
        filteredPhotos.reduce(0) { $0 + $1.fileSize }
    }

    var selectedBytes: Int64 {
        let selected = selectedFiles
        return index.photos
            .filter { selected.contains($0.url) }
            .reduce(0) { $0 + $1.fileSize }
    }

    var selectedIDPhotoCount: Int {
        let selected = selectedFiles
        return index.photos.filter {
            selected.contains($0.url) && $0.matches(bucket: .idPhoto)
        }.count
    }

    var hasActiveFilters: Bool {
        !selectedBuckets.isEmpty
            || peopleFilter != .all
            || filterCriteria.isActive
            || !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    func bucketCount(for bucket: CleanupBucket) -> Int {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return index.photos.filter { photo in
            guard photo.matches(bucket: bucket) else { return false }
            guard peopleFilter.matches(faceSummary: photo.faceSummary) else { return false }
            guard filterCriteria.matches(fileSize: photo.fileSize, creationDate: photo.creationDate) else { return false }
            if !query.isEmpty && !photo.url.lastPathComponent.lowercased().contains(query) {
                return false
            }
            return true
        }.count
    }

    func peopleCount(for filter: PeopleFilter) -> Int {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return index.photos.filter { photo in
            guard filter.matches(faceSummary: photo.faceSummary) else { return false }
            if !selectedBuckets.isEmpty && photo.buckets.isDisjoint(with: selectedBuckets) { return false }
            guard filterCriteria.matches(fileSize: photo.fileSize, creationDate: photo.creationDate) else { return false }
            if !query.isEmpty && !photo.url.lastPathComponent.lowercased().contains(query) {
                return false
            }
            return true
        }.count
    }

    func needsConfirmation(for urls: [URL]) -> Bool {
        if urls.count > Self.bulkDeleteConfirmationThreshold { return true }
        let urlSet = Set(urls)
        return index.photos.contains { urlSet.contains($0.url) && $0.matches(bucket: .idPhoto) }
    }

    func photo(for url: URL) -> IndexedPhoto? {
        index.photos.first(where: { $0.url == url })
    }

    // MARK: - Actions

    func toggleBucket(_ bucket: CleanupBucket) {
        if selectedBuckets.contains(bucket) {
            selectedBuckets.remove(bucket)
        } else {
            selectedBuckets.insert(bucket)
        }
    }

    func toggleSelection(for url: URL) {
        if selectedFiles.contains(url) {
            selectedFiles.remove(url)
        } else {
            selectedFiles.insert(url)
        }
    }

    func selectAllFiltered() {
        selectedFiles.formUnion(filteredPhotos.map(\.url))
    }

    func clearSelection() {
        selectedFiles.removeAll()
    }

    func clearAllFilters() {
        selectedBuckets.removeAll()
        peopleFilter = .all
        filterCriteria.reset()
        searchQuery = ""
    }

    func removeDeleted(urls: Set<URL>) {
        guard !urls.isEmpty else { return }
        let remaining = index.photos.filter { !urls.contains($0.url) }
        index = SmartCleanupIndex(
            photos: remaining,
            skippedSummary: index.skippedSummary,
            source: index.source
        )
        selectedFiles.subtract(urls)
    }

    func restorePhoto(_ photo: IndexedPhoto) {
        guard !index.photos.contains(where: { $0.url == photo.url }) else { return }
        var updated = index.photos
        updated.append(photo)
        index = SmartCleanupIndex(
            photos: updated,
            skippedSummary: index.skippedSummary,
            source: index.source
        )
    }

    // MARK: - Sorting

    private func sort(_ photos: [IndexedPhoto]) -> [IndexedPhoto] {
        switch sortOption {
        case .largestFirst:
            return photos.sorted { $0.fileSize > $1.fileSize }
        case .smallestFirst:
            return photos.sorted { $0.fileSize < $1.fileSize }
        case .newestFirst:
            return photos.sorted {
                let lhs = $0.creationDate ?? .distantPast
                let rhs = $1.creationDate ?? .distantPast
                return lhs > rhs
            }
        case .oldestFirst:
            return photos.sorted {
                let lhs = $0.creationDate ?? .distantFuture
                let rhs = $1.creationDate ?? .distantFuture
                return lhs < rhs
            }
        case .nameAsc:
            return photos.sorted {
                $0.url.lastPathComponent.localizedCaseInsensitiveCompare($1.url.lastPathComponent) == .orderedAscending
            }
        }
    }
}
