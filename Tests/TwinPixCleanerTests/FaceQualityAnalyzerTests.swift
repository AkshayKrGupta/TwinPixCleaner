import Foundation
import Testing
@testable import TwinPixCleaner

@Suite("FaceQualityAnalyzer Tests")
struct FaceQualityAnalyzerTests {

    @Test("Centered upright single face with uniform background qualifies as passport headshot")
    func testValidPassportHeadshot() {
        let face = NormalizedRect(x: 0.35, y: 0.38, width: 0.30, height: 0.34)
        let result = FaceQualityAnalyzer.isPassportHeadshot(
            faceCount: 1,
            primaryFace: face,
            rollRadians: 0.05,
            borderStdDev: 0.08
        )
        #expect(result)
    }

    @Test("Multiple faces never qualify as passport headshot")
    func testMultipleFacesRejected() {
        let face = NormalizedRect(x: 0.35, y: 0.38, width: 0.30, height: 0.34)
        #expect(!FaceQualityAnalyzer.isPassportHeadshot(faceCount: 2, primaryFace: face))
        #expect(!FaceQualityAnalyzer.isPassportHeadshot(faceCount: 0, primaryFace: nil))
    }

    @Test("Off-center, tilted, tiny, or busy-background faces are rejected")
    func testNonHeadshotRejected() {
        let centered = NormalizedRect(x: 0.35, y: 0.38, width: 0.30, height: 0.34)
        let offCenter = NormalizedRect(x: 0.05, y: 0.40, width: 0.25, height: 0.30)
        let tiny = NormalizedRect(x: 0.45, y: 0.45, width: 0.08, height: 0.09)
        let tooClose = NormalizedRect(x: 0.15, y: 0.10, width: 0.70, height: 0.80)

        #expect(!FaceQualityAnalyzer.isPassportHeadshot(faceCount: 1, primaryFace: offCenter))
        #expect(!FaceQualityAnalyzer.isPassportHeadshot(faceCount: 1, primaryFace: tiny))
        #expect(!FaceQualityAnalyzer.isPassportHeadshot(faceCount: 1, primaryFace: tooClose))
        #expect(!FaceQualityAnalyzer.isPassportHeadshot(faceCount: 1, primaryFace: centered, rollRadians: 0.45))
        #expect(!FaceQualityAnalyzer.isPassportHeadshot(faceCount: 1, primaryFace: centered, borderStdDev: 0.40))
    }
}
