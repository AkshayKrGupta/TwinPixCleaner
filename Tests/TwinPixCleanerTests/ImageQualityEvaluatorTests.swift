import AppKit
import Foundation
import Testing
@testable import TwinPixCleaner

@Suite("ImageQualityEvaluator Tests")
struct ImageQualityEvaluatorTests {

    @Test("Higher resolution is preferred over lower resolution")
    func testHigherResolutionPreferred() {
        let lowRes = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/low.jpg"),
            pixelWidth: 1920,
            pixelHeight: 1080,
            fileSize: 5_000_000,
            creationDate: Date(timeIntervalSince1970: 1000)
        )
        let highRes = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/high.jpg"),
            pixelWidth: 4032,
            pixelHeight: 3024,
            fileSize: 3_000_000,
            creationDate: Date(timeIntervalSince1970: 2000)
        )

        #expect(lowRes < highRes)
        #expect([lowRes, highRes].max()?.url == highRes.url)
    }

    @Test("Higher bit depth is preferred when resolutions are identical")
    func testHigherBitDepthPreferred() {
        let sdr = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/sdr.jpg"),
            pixelWidth: 4032,
            pixelHeight: 3024,
            fileSize: 3_000_000,
            bitDepth: 8
        )
        let hdr = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/hdr.heic"),
            pixelWidth: 4032,
            pixelHeight: 3024,
            fileSize: 3_000_000,
            bitDepth: 10
        )

        #expect(sdr < hdr)
        #expect([sdr, hdr].max()?.url == hdr.url)
    }

    @Test("RAW and Lossless formats are preferred over lossy formats")
    func testFormatTierPreferred() {
        let jpeg = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/photo.jpg"),
            pixelWidth: 4000,
            pixelHeight: 3000,
            fileSize: 4_000_000,
            formatTier: 1
        )
        let raw = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/photo.dng"),
            pixelWidth: 4000,
            pixelHeight: 3000,
            fileSize: 4_000_000,
            formatTier: 4
        )

        #expect(jpeg < raw)
        #expect([jpeg, raw].max()?.url == raw.url)
    }

    @Test("EXIF presence is preferred when other metrics are identical")
    func testExifPresencePreferred() {
        let stripped = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/stripped.jpg"),
            pixelWidth: 4000,
            pixelHeight: 3000,
            fileSize: 2_000_000,
            hasExif: false
        )
        let original = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/original.jpg"),
            pixelWidth: 4000,
            pixelHeight: 3000,
            fileSize: 2_000_000,
            hasExif: true
        )

        #expect(stripped < original)
        #expect([stripped, original].max()?.url == original.url)
    }

    @Test("Larger file size is preferred when format, resolution and bit depth are equal")
    func testLargerFileSizePreferredWhenResolutionsEqual() {
        let smaller = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/compressed.jpg"),
            pixelWidth: 4032,
            pixelHeight: 3024,
            fileSize: 1_500_000,
            creationDate: Date(timeIntervalSince1970: 1000)
        )
        let larger = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/original.jpg"),
            pixelWidth: 4032,
            pixelHeight: 3024,
            fileSize: 4_500_000,
            creationDate: Date(timeIntervalSince1970: 2000)
        )

        #expect(smaller < larger)
        #expect([smaller, larger].max()?.url == larger.url)
    }

    @Test("Older creation date is preferred when resolution and size are identical")
    func testOlderCreationDatePreferredWhenEqualQuality() {
        let olderOriginal = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/original.jpg"),
            pixelWidth: 4032,
            pixelHeight: 3024,
            fileSize: 2_000_000,
            creationDate: Date(timeIntervalSince1970: 1000)
        )
        let newerCopy = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/copy.jpg"),
            pixelWidth: 4032,
            pixelHeight: 3024,
            fileSize: 2_000_000,
            creationDate: Date(timeIntervalSince1970: 2000)
        )

        #expect(newerCopy < olderOriginal)
        #expect([newerCopy, olderOriginal].max()?.url == olderOriginal.url)
    }

    @Test("Photos asset URLs tie-breaker works deterministically")
    func testPhotosAssetTieBreaker() {
        let url1 = URL(string: "photos://asset?id=AAA")!
        let url2 = URL(string: "photos://asset?id=BBB")!

        let info1 = ImageQualityInfo(url: url1, pixelWidth: 100, pixelHeight: 100, fileSize: 100)
        let info2 = ImageQualityInfo(url: url2, pixelWidth: 100, pixelHeight: 100, fileSize: 100)

        #expect(info2 < info1)
        #expect([info1, info2].max()?.url == url1)
    }

    @Test("Select all duplicates retains one copy and marks the others for deletion")
    @MainActor
    func testSelectAllDuplicatesRetainsOneCopy() {
        let vm = AppViewModel()
        let url1 = URL(fileURLWithPath: "/tmp/file1.jpg")
        let url2 = URL(fileURLWithPath: "/tmp/file2.jpg")
        let url3 = URL(fileURLWithPath: "/tmp/file3.jpg")

        let group = DuplicateGroup(hash: "test-group", fileSize: 100, fileURLs: [url1, url2, url3])
        vm.state = .results([group])

        vm.selectAllDuplicates(in: group)

        // Exactly 2 of the 3 should be selected for deletion, exactly 1 preserved
        #expect(vm.selectedFiles.count == 2)
        let unselected = group.fileURLs.filter { !vm.selectedFiles.contains($0) }
        #expect(unselected.count == 1)
    }

    private func writePNG(to url: URL, width: Int, height: Int, color: NSColor = .red) throws {
        let image = NSImage(size: NSSize(width: width, height: height))
        image.lockFocus()
        color.setFill()
        NSRect(x: 0, y: 0, width: width, height: height).fill()
        image.unlockFocus()
        guard let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "ImageQualityEvaluatorTests", code: 1)
        }
        try png.write(to: url)
    }

    @MainActor
    private func waitForGlobalSelection(_ vm: AppViewModel) async {
        for _ in 0..<200 {
            if !vm.isSelectingAllDuplicates { return }
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    @Test("Global select all duplicates keeps highest-resolution copy in every set and matches per-set selection")
    @MainActor
    func testSelectAllDuplicatesAcrossAllGroupsMatchesPerSet() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TwinPixQualityGlobal_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let g1High = dir.appendingPathComponent("g1_high.png")
        let g1Low = dir.appendingPathComponent("g1_low.png")
        let g1Mid = dir.appendingPathComponent("g1_mid.png")
        try writePNG(to: g1High, width: 200, height: 200)
        try writePNG(to: g1Low, width: 40, height: 40)
        try writePNG(to: g1Mid, width: 100, height: 100)

        let g2High = dir.appendingPathComponent("g2_high.png")
        let g2Low = dir.appendingPathComponent("g2_low.png")
        try writePNG(to: g2High, width: 160, height: 120, color: .blue)
        try writePNG(to: g2Low, width: 80, height: 60, color: .blue)

        let g1 = DuplicateGroup(hash: "g1", fileSize: 100, fileURLs: [g1Low, g1High, g1Mid])
        let g2 = DuplicateGroup(hash: "g2", fileSize: 100, fileURLs: [g2Low, g2High])

        // Per-set baseline
        let perSetVM = AppViewModel()
        perSetVM.state = .results([g1, g2])
        perSetVM.selectAllDuplicates(in: g1)
        perSetVM.selectAllDuplicates(in: g2)

        // Global action (starts with uncached URLs)
        let globalVM = AppViewModel()
        globalVM.state = .results([g1, g2])
        globalVM.selectAllDuplicatesAcrossAllGroups()
        await waitForGlobalSelection(globalVM)

        #expect(globalVM.selectedFiles == perSetVM.selectedFiles)
        #expect(globalVM.selectedFiles == Set([g1Low, g1Mid, g2Low]))
        #expect(!globalVM.selectedFiles.contains(g1High))
        #expect(!globalVM.selectedFiles.contains(g2High))
    }

    @Test("Global select all duplicates deselects manually selected best-quality photo and skips single-item group")
    @MainActor
    func testSelectAllDuplicatesDeselectsManualBestAndSkipsSingleItemGroup() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TwinPixQualityManual_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let high = dir.appendingPathComponent("high.png")
        let low = dir.appendingPathComponent("low.png")
        let solo = dir.appendingPathComponent("solo.png")
        try writePNG(to: high, width: 180, height: 180)
        try writePNG(to: low, width: 60, height: 60)
        try writePNG(to: solo, width: 50, height: 50)

        let group = DuplicateGroup(hash: "pair", fileSize: 100, fileURLs: [high, low])
        let singleGroup = DuplicateGroup(hash: "solo", fileSize: 100, fileURLs: [solo])

        let vm = AppViewModel()
        vm.state = .results([group, singleGroup])
        vm.selectedFiles = [high]

        vm.selectAllDuplicatesAcrossAllGroups()
        await waitForGlobalSelection(vm)

        #expect(vm.selectedFiles == Set([low]))
        #expect(!vm.selectedFiles.contains(high))
        #expect(!vm.selectedFiles.contains(solo))
    }

    @Test("Global select all duplicates works synchronously on warm cache")
    @MainActor
    func testSelectAllDuplicatesWarmCache() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("TwinPixQualityWarm_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let high = dir.appendingPathComponent("high.png")
        let low = dir.appendingPathComponent("low.png")
        try writePNG(to: high, width: 150, height: 150)
        try writePNG(to: low, width: 50, height: 50)

        let group = DuplicateGroup(hash: "warm", fileSize: 100, fileURLs: [high, low])
        let vm = AppViewModel()
        vm.state = .results([group])

        // Warm cache
        _ = vm.getQualityInfo(for: high)
        _ = vm.getQualityInfo(for: low)

        vm.selectAllDuplicatesAcrossAllGroups()

        #expect(!vm.isSelectingAllDuplicates)
        #expect(vm.selectedFiles == Set([low]))
    }

    @Test("Face capture quality prefers sharper face when resolutions are comparable")
    func testFaceQualityBeatsSlightlyLargerBlurryFace() {
        let blurryLarger = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/blurry.jpg"),
            pixelWidth: 4000,
            pixelHeight: 3000,
            fileSize: 5_000_000,
            faceCaptureQuality: 0.25
        )
        let sharpSlightlySmaller = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/sharp.jpg"),
            pixelWidth: 3200,
            pixelHeight: 2400,
            fileSize: 3_500_000,
            faceCaptureQuality: 0.72
        )

        #expect(ImageQualityEvaluator.bestQualityURL(in: [blurryLarger, sharpSlightlySmaller], considerFaceQuality: true) == sharpSlightlySmaller.url)
        #expect(ImageQualityEvaluator.bestQualityURL(in: [blurryLarger, sharpSlightlySmaller], considerFaceQuality: false) == blurryLarger.url)
    }

    @Test("Face capture quality selection is order-independent (no transitivity cycle)")
    func testFaceQualitySelectionOrderIndependent() {
        let a = ImageQualityInfo(url: URL(fileURLWithPath: "/tmp/a.jpg"), pixelWidth: 4000, pixelHeight: 3000, fileSize: 5_000_000, faceCaptureQuality: 0.40)
        let b = ImageQualityInfo(url: URL(fileURLWithPath: "/tmp/b.jpg"), pixelWidth: 3600, pixelHeight: 2700, fileSize: 4_000_000, faceCaptureQuality: 0.45)
        let c = ImageQualityInfo(url: URL(fileURLWithPath: "/tmp/c.jpg"), pixelWidth: 3200, pixelHeight: 2400, fileSize: 3_500_000, faceCaptureQuality: 0.50)

        let r1 = ImageQualityEvaluator.bestQualityURL(in: [a, b, c], considerFaceQuality: true)
        let r2 = ImageQualityEvaluator.bestQualityURL(in: [c, b, a], considerFaceQuality: true)
        let r3 = ImageQualityEvaluator.bestQualityURL(in: [b, c, a], considerFaceQuality: true)

        #expect(r1 == c.url)
        #expect(r2 == c.url)
        #expect(r3 == c.url)
        // Strict header ordering remains transitive: c < b < a
        #expect(c < b && b < a && c < a)
    }

    @Test("Face capture quality does not override a much higher resolution (>2x) copy")
    func testFaceQualityRespectsHugeResolutionGap() {
        let hugeRes = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/huge.jpg"),
            pixelWidth: 6000,
            pixelHeight: 4000,
            fileSize: 10_000_000,
            faceCaptureQuality: 0.40
        )
        let tinyThumb = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/thumb.jpg"),
            pixelWidth: 1000,
            pixelHeight: 750,
            fileSize: 400_000,
            faceCaptureQuality: 0.85
        )

        #expect(ImageQualityEvaluator.bestQualityURL(in: [hugeRes, tinyThumb], considerFaceQuality: true) == hugeRes.url)
    }

    @Test("Small face quality delta falls back to resolution and metadata hierarchy")
    func testSmallFaceQualityDeltaFallsBack() {
        let lowerRes = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/a.jpg"),
            pixelWidth: 3000,
            pixelHeight: 2000,
            fileSize: 3_000_000,
            faceCaptureQuality: 0.63
        )
        let higherRes = ImageQualityInfo(
            url: URL(fileURLWithPath: "/tmp/b.jpg"),
            pixelWidth: 4000,
            pixelHeight: 3000,
            fileSize: 4_000_000,
            faceCaptureQuality: 0.60
        )

        #expect(ImageQualityEvaluator.bestQualityURL(in: [lowerRes, higherRes], considerFaceQuality: true) == higherRes.url)
    }

    @Test("DuplicateGroup.isVisualMatch distinguishes similar clusters from exact hashes")
    func testDuplicateGroupIsVisualMatch() {
        let exact = DuplicateGroup(hash: "a3f5c019e8", fileSize: 100, fileURLs: [])
        let similarFile = DuplicateGroup(hash: "SIMILAR-1234", fileSize: 100, fileURLs: [])
        let similarPhoto = DuplicateGroup(hash: "visual-5678", fileSize: 100, fileURLs: [])

        #expect(!exact.isVisualMatch)
        #expect(similarFile.isVisualMatch)
        #expect(similarPhoto.isVisualMatch)
    }
}
