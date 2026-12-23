import Foundation
import Testing
@testable import TwinPixCleaner

@Suite("PhotoClassifier Tests")
struct PhotoClassifierTests {

    private func line(_ text: String, confidence: Float = 0.92) -> ClassificationSignals.RecognizedTextLine {
        .init(text: text, confidence: confidence)
    }

    @Test("Screenshot metadata always flags screenshot bucket")
    func testScreenshotMetadata() {
        let signals = ClassificationSignals(isScreenshotMetadata: true)
        let matches = PhotoClassifier.classify(signals: signals)
        #expect(matches.contains(where: { $0.bucket == .screenshot }))
    }

    @Test("PNG with screen aspect ratio and no camera EXIF flags screenshot")
    func testScreenshotHeuristic() {
        let signals = ClassificationSignals(
            hasCameraEXIF: false,
            isPNG: true,
            imageWidth: 2560,
            imageHeight: 1600
        )
        let matches = PhotoClassifier.classify(signals: signals)
        #expect(matches.contains(where: { $0.bucket == .screenshot }))
    }

    @Test("Receipt OCR keywords and price lines flag receiptDocument bucket")
    func testReceiptClassification() {
        let signals = ClassificationSignals(
            hasCameraEXIF: true,
            sharpnessScore: 0.02,
            classificationLabels: ["document": 0.55],
            recognizedLines: [
                line("COFFEE SHOP"),
                line("Latte $4.50"),
                line("Subtotal $4.50"),
                line("Tax $0.45"),
                line("Total $4.95"),
                line("Thank you!")
            ]
        )
        let matches = PhotoClassifier.classify(signals: signals)
        #expect(matches.contains(where: { $0.bucket == .receiptDocument }))
        #expect(!matches.contains(where: { $0.bucket == .handwrittenNote }))
    }

    @Test("Handwriting label and OCR flags handwrittenNote bucket")
    func testHandwrittenNoteClassification() {
        let signals = ClassificationSignals(
            hasCameraEXIF: true,
            sharpnessScore: 0.015,
            classificationLabels: ["notebook": 0.62, "handwriting": 0.58],
            recognizedLines: [
                line("Meeting agenda", confidence: 0.55),
                line("Review Q1 roadmap", confidence: 0.48)
            ]
        )
        let matches = PhotoClassifier.classify(signals: signals)
        #expect(matches.contains(where: { $0.bucket == .handwrittenNote }))
        #expect(!matches.contains(where: { $0.bucket == .receiptDocument }))
    }

    @Test("Card rectangle with face and ID keywords flags ID Photo (.idCard)")
    func testIDCardClassification() {
        let signals = ClassificationSignals(
            hasCameraEXIF: true,
            sharpnessScore: 0.02,
            recognizedLines: [
                line("NATIONAL IDENTITY CARD"),
                line("Date of Birth 01/02/1990"),
                line("Expiry 01/02/2030")
            ],
            detectedCardAspectRatios: [1.58],
            faceInsideCardRect: true
        )
        let matches = PhotoClassifier.classify(signals: signals)
        let idMatch = matches.first(where: { $0.bucket == .idPhoto })
        #expect(idMatch != nil)
        #expect(idMatch?.subtype == .idCard)
    }

    @Test("College or student ID card keywords flag ID Photo (.idCard)")
    func testCollegeIDCardClassification() {
        let signals = ClassificationSignals(
            hasCameraEXIF: true,
            sharpnessScore: 0.02,
            recognizedLines: [
                line("STATE UNIVERSITY"),
                line("STUDENT ID CARD"),
                line("Roll No 2024CS01")
            ],
            detectedCardAspectRatios: [1.56]
        )
        let matches = PhotoClassifier.classify(signals: signals)
        let idMatch = matches.first(where: { $0.bucket == .idPhoto })
        #expect(idMatch != nil)
        #expect(idMatch?.subtype == .idCard)
    }

    @Test("Individual centered headshot does NOT flag ID Photo bucket")
    func testIndividualHeadshotExcludedFromIDPhoto() {
        let face = FaceSummary(
            faceCount: 1,
            captureQuality: 0.78,
            isPassportHeadshot: true,
            primaryFaceRect: NormalizedRect(x: 0.35, y: 0.40, width: 0.30, height: 0.32)
        )
        let signals = ClassificationSignals(
            hasCameraEXIF: true,
            sharpnessScore: 0.02,
            faceSummary: face
        )
        let matches = PhotoClassifier.classify(signals: signals)
        #expect(!matches.contains(where: { $0.bucket == .idPhoto }))
    }

    @Test("Blurry face and large file size trigger their respective buckets")
    func testBlurryAndLargeFile() {
        let blurryFace = FaceSummary(faceCount: 1, captureQuality: 0.15, isPassportHeadshot: false)
        let signals = ClassificationSignals(
            hasCameraEXIF: true,
            fileSize: 12_500_000,
            sharpnessScore: 0.001,
            faceSummary: blurryFace
        )
        let matches = PhotoClassifier.classify(signals: signals)
        #expect(matches.contains(where: { $0.bucket == .blurry }))
        #expect(matches.contains(where: { $0.bucket == .largeFile }))
    }

    @Test("Clean normal outdoor photo does not trigger false positive cleanup buckets")
    func testCleanPhotoNoFalsePositives() {
        let signals = ClassificationSignals(
            hasCameraEXIF: true,
            fileSize: 2_500_000,
            sharpnessScore: 0.03,
            faceSummary: FaceSummary(faceCount: 2, captureQuality: 0.75, isPassportHeadshot: false),
            classificationLabels: ["outdoor": 0.95, "mountain": 0.88]
        )
        let matches = PhotoClassifier.classify(signals: signals)
        #expect(matches.isEmpty)
    }
}
