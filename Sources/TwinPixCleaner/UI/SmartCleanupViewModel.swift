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

/// Manages sidebar navigation, combinable filters, sort, selection, and stats for Smart Cleanup.
@MainActor
final class SmartCleanupViewModel: ObservableObject {
    @Published private(set) var index: SmartCleanupIndex
    /// Active Smart Cleanup bucket selected in the sidebar (`nil` = All Photos).
    @Published var activeBucket: CleanupBucket? = nil
    /// Combinable people filter applied on top of `activeBucket`.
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

    var activeTitle: String {
        activeBucket?.displayName ?? "All Photos"
    }

    var filteredPhotos: [IndexedPhoto] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matches = index.photos.filter { photo in
            if let bucket = activeBucket, !photo.matches(bucket: bucket) {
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

    var areAllFilteredSelected: Bool {
        let filtered = filteredPhotos
        guard !filtered.isEmpty else { return false }
        return filtered.allSatisfy { selectedFiles.contains($0.url) }
    }

    var hasActiveSecondaryFilters: Bool {
        peopleFilter != .all
            || filterCriteria.isActive
            || !searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var hasActiveFilters: Bool {
        activeBucket != nil || hasActiveSecondaryFilters
    }

    /// Count for a sidebar bucket row (`nil` = All Photos), respecting active secondary filters.
    func bucketCount(for bucket: CleanupBucket?) -> Int {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return index.photos.filter { photo in
            if let bucket, !photo.matches(bucket: bucket) { return false }
            guard peopleFilter.matches(faceSummary: photo.faceSummary) else { return false }
            guard filterCriteria.matches(fileSize: photo.fileSize, creationDate: photo.creationDate) else { return false }
            if !query.isEmpty && !photo.url.lastPathComponent.lowercased().contains(query) {
                return false
            }
            return true
        }.count
    }

    /// Count for a sidebar People filter row, respecting `activeBucket` and date/size/search filters.
    func peopleCount(for filter: PeopleFilter) -> Int {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return index.photos.filter { photo in
            guard filter.matches(faceSummary: photo.faceSummary) else { return false }
            if let bucket = activeBucket, !photo.matches(bucket: bucket) { return false }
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

    func selectBucket(_ bucket: CleanupBucket?) {
        activeBucket = bucket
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

    func toggleSelectAllFiltered() {
        let urls = Set(filteredPhotos.map(\.url))
        guard !urls.isEmpty else { return }
        if areAllFilteredSelected {
            selectedFiles.subtract(urls)
        } else {
            selectedFiles.formUnion(urls)
        }
    }

    func clearSelection() {
        selectedFiles.removeAll()
    }

    func clearSecondaryFilters() {
        peopleFilter = .all
        filterCriteria.reset()
        searchQuery = ""
    }

    func clearAllFilters() {
        activeBucket = nil
        clearSecondaryFilters()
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
