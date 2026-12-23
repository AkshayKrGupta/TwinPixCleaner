import XCTest
@testable import TwinPixCleaner

final class DuplicateStatsTests: XCTestCase {

    private func makeURL(_ name: String) -> URL {
        URL(fileURLWithPath: "/tmp/\(name)")
    }

    func testEmptyGroups() {
        let stats = DuplicateStats(groups: [])

        XCTAssertEqual(stats.setCount, 0)
        XCTAssertEqual(stats.totalPhotos, 0)
        XCTAssertEqual(stats.duplicateCount, 0)
        XCTAssertEqual(stats.potentialSavings, 0)
        XCTAssertEqual(stats.setsLabel, "Duplicate Sets")
        XCTAssertEqual(stats.duplicatesLabel, "Duplicate Photos")
    }

    func testSingleSetOfTwoPhotosUsesSingularLabels() {
        let group = DuplicateGroup(
            hash: "h1",
            fileSize: 1_000,
            fileURLs: [makeURL("a.jpg"), makeURL("b.jpg")]
        )
        let stats = DuplicateStats(groups: [group])

        XCTAssertEqual(stats.setCount, 1)
        XCTAssertEqual(stats.totalPhotos, 2)
        XCTAssertEqual(stats.duplicateCount, 1)
        XCTAssertEqual(stats.potentialSavings, 1_000)
        XCTAssertEqual(stats.setsLabel, "Duplicate Set")
        XCTAssertEqual(stats.duplicatesLabel, "Duplicate Photo")
    }

    func testSingleSetOfThreePhotosCountsTwoDuplicates() {
        let group = DuplicateGroup(
            hash: "h1",
            fileSize: 2_500,
            fileURLs: [makeURL("a.jpg"), makeURL("b.jpg"), makeURL("c.jpg")]
        )
        let stats = DuplicateStats(groups: [group])

        XCTAssertEqual(stats.setCount, 1)
        XCTAssertEqual(stats.totalPhotos, 3)
        XCTAssertEqual(stats.duplicateCount, 2)
        XCTAssertEqual(stats.potentialSavings, 5_000)
        XCTAssertEqual(stats.setsLabel, "Duplicate Set")
        XCTAssertEqual(stats.duplicatesLabel, "Duplicate Photos")
    }

    func testMultipleSetsOfVaryingSizes() {
        let g1 = DuplicateGroup(
            hash: "h1",
            fileSize: 1_000,
            fileURLs: [makeURL("a1.jpg"), makeURL("a2.jpg")]
        )
        let g2 = DuplicateGroup(
            hash: "h2",
            fileSize: 500,
            fileURLs: [makeURL("b1.jpg"), makeURL("b2.jpg"), makeURL("b3.jpg")]
        )
        let g3 = DuplicateGroup(
            hash: "h3",
            fileSize: 2_000,
            fileURLs: [makeURL("c1.jpg"), makeURL("c2.jpg"), makeURL("c3.jpg"), makeURL("c4.jpg")]
        )
        let stats = DuplicateStats(groups: [g1, g2, g3])

        XCTAssertEqual(stats.setCount, 3)
        XCTAssertEqual(stats.totalPhotos, 9)
        XCTAssertEqual(stats.duplicateCount, 6)
        XCTAssertEqual(stats.potentialSavings, 1_000 + 1_000 + 6_000)
        XCTAssertEqual(stats.setsLabel, "Duplicate Sets")
        XCTAssertEqual(stats.duplicatesLabel, "Duplicate Photos")
    }

    func testUnderflowProtectionForEmptyOrSingleItemGroup() {
        let empty = DuplicateGroup(hash: "empty", fileSize: 1_000, fileURLs: [])
        let single = DuplicateGroup(hash: "single", fileSize: 2_000, fileURLs: [makeURL("only.jpg")])
        let stats = DuplicateStats(groups: [empty, single])

        XCTAssertEqual(stats.setCount, 2)
        XCTAssertEqual(stats.totalPhotos, 1)
        XCTAssertEqual(stats.duplicateCount, 0)
        XCTAssertEqual(stats.potentialSavings, 0)
    }
}
