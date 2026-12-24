import Foundation
import Testing
@testable import TwinPixCleaner

@Suite("SmartCleanupViewModel Tests")
struct SmartCleanupViewModelTests {

    private func makeSampleIndex() -> SmartCleanupIndex {
        let now = Date()
        let old = Calendar.current.date(byAdding: .year, value: -2, to: now)!

        let screenshot = IndexedPhoto(
            url: URL(fileURLWithPath: "/tmp/Screenshot 1.png"),
            fileSize: 2_000_000,
            creationDate: now,
            sharpnessScore: 0.05,
            faceSummary: .empty,
            matches: [BucketMatch(bucket: .screenshot, confidence: 1.0)]
        )
        let oldReceipt = IndexedPhoto(
            url: URL(fileURLWithPath: "/tmp/receipt_coffee.jpg"),
            fileSize: 6_000_000,
            creationDate: old,
            sharpnessScore: 0.02,
            faceSummary: .empty,
            matches: [BucketMatch(bucket: .receiptDocument, confidence: 0.9)]
        )
        let groupPhoto = IndexedPhoto(
            url: URL(fileURLWithPath: "/tmp/party.jpg"),
            fileSize: 12_000_000,
            creationDate: old,
            sharpnessScore: 0.001,
            faceSummary: FaceSummary(faceCount: 3, captureQuality: 0.2, isPassportHeadshot: false),
            matches: [
                BucketMatch(bucket: .blurry, confidence: 0.85),
                BucketMatch(bucket: .largeFile, confidence: 1.0)
            ]
        )
        let idCard = IndexedPhoto(
            url: URL(fileURLWithPath: "/tmp/college_id.jpg"),
            fileSize: 1_500_000,
            creationDate: now,
            sharpnessScore: 0.04,
            faceSummary: FaceSummary(faceCount: 1, captureQuality: 0.72, isPassportHeadshot: false),
            matches: [BucketMatch(bucket: .idPhoto, confidence: 0.85, subtype: .idCard)]
        )

        return SmartCleanupIndex(
            photos: [screenshot, oldReceipt, groupPhoto, idCard],
            skippedSummary: SkippedSummary(),
            source: .folder(URL(fileURLWithPath: "/tmp"))
        )
    }

    @Test("Sidebar activeBucket switches cleanly and nil shows all photos")
    @MainActor
    func testActiveBucketSwitching() {
        let vm = SmartCleanupViewModel(index: makeSampleIndex())
        #expect(vm.activeBucket == nil)
        #expect(vm.filteredPhotos.count == 4)

        vm.selectBucket(.screenshot)
        #expect(vm.filteredPhotos.map(\.url.lastPathComponent) == ["Screenshot 1.png"])
        #expect(vm.activeTitle == "Screenshots")

        vm.selectBucket(.receiptDocument)
        #expect(vm.filteredPhotos.map(\.url.lastPathComponent) == ["receipt_coffee.jpg"])

        vm.selectBucket(nil)
        #expect(vm.filteredPhotos.count == 4)
    }

    @Test("Combining bucket, people, age, and size filters uses AND logic")
    @MainActor
    func testCombinedFiltersAND() {
        let vm = SmartCleanupViewModel(index: makeSampleIndex())
        vm.selectBucket(.blurry)
        vm.peopleFilter = .group
        vm.filterCriteria = PhotoFilterCriteria(age: .olderThan1Year, minSize: .atLeast10MB)

        #expect(vm.filteredPhotos.count == 1)
        #expect(vm.filteredPhotos.first?.url.lastPathComponent == "party.jpg")
    }

    @Test("Filename search narrows results and clearAllFilters resets everything")
    @MainActor
    func testSearchAndClear() {
        let vm = SmartCleanupViewModel(index: makeSampleIndex())
        vm.searchQuery = "coffee"
        #expect(vm.filteredPhotos.map(\.url.lastPathComponent) == ["receipt_coffee.jpg"])

        vm.selectBucket(.screenshot)
        #expect(vm.filteredPhotos.isEmpty)

        vm.clearAllFilters()
        #expect(vm.filteredPhotos.count == 4)
        #expect(!vm.hasActiveFilters)
    }

    @Test("toggleSelectAllFiltered selects and deselects filtered set cleanly")
    @MainActor
    func testToggleSelectAllFiltered() {
        let vm = SmartCleanupViewModel(index: makeSampleIndex())
        vm.selectBucket(.screenshot)

        vm.toggleSelectAllFiltered()
        #expect(vm.areAllFilteredSelected)
        #expect(vm.selectedFiles.count == 1)

        vm.toggleSelectAllFiltered()
        #expect(!vm.areAllFilteredSelected)
        #expect(vm.selectedFiles.isEmpty)
    }

    @Test("ID photos and >20 batches trigger deletion confirmation")
    @MainActor
    func testDeletionConfirmationGuard() {
        let vm = SmartCleanupViewModel(index: makeSampleIndex())
        let idURL = URL(fileURLWithPath: "/tmp/college_id.jpg")
        let shotURL = URL(fileURLWithPath: "/tmp/Screenshot 1.png")

        #expect(vm.needsConfirmation(for: [idURL]))
        #expect(!vm.needsConfirmation(for: [shotURL]))
        #expect(vm.needsConfirmation(for: (0..<21).map { URL(fileURLWithPath: "/tmp/p\($0).jpg") }))
    }

    @Test("removeDeleted and restorePhoto keep index and counts accurate")
    @MainActor
    func testRemoveAndRestore() {
        let vm = SmartCleanupViewModel(index: makeSampleIndex())
        let target = vm.photo(for: URL(fileURLWithPath: "/tmp/receipt_coffee.jpg"))!
        vm.selectedFiles.insert(target.url)

        vm.removeDeleted(urls: [target.url])
        #expect(vm.index.photos.count == 3)
        #expect(vm.selectedFiles.isEmpty)
        #expect(vm.bucketCount(for: .receiptDocument) == 0)

        vm.restorePhoto(target)
        #expect(vm.index.photos.count == 4)
        #expect(vm.bucketCount(for: .receiptDocument) == 1)
    }
}
