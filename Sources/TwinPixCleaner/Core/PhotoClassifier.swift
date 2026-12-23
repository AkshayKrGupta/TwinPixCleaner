import Foundation
import CoreGraphics
import Vision

/// Pure, serializable input signals collected during a single Vision/metadata pass.
/// Separating signal extraction from `PhotoClassifier.classify(signals:)` makes all
/// bucket rules 100% deterministic and unit-testable without sample image fixtures.
public struct ClassificationSignals: Sendable {
    public let isScreenshotMetadata: Bool
    public let hasCameraEXIF: Bool
    public let isPNG: Bool
    public let imageWidth: Int
    public let imageHeight: Int
    public let fileSize: Int64
    public let sharpnessScore: Float
    public let faceSummary: FaceSummary
    public let classificationLabels: [String: Float]
    public let recognizedLines: [RecognizedTextLine]
    public let detectedCardAspectRatios: [Double]
    public let faceInsideCardRect: Bool

    public struct RecognizedTextLine: Sendable {
        public let text: String
        public let confidence: Float

        public init(text: String, confidence: Float) {
            self.text = text
            self.confidence = confidence
        }
    }

    public init(
        isScreenshotMetadata: Bool = false,
        hasCameraEXIF: Bool = false,
        isPNG: Bool = false,
        imageWidth: Int = 0,
        imageHeight: Int = 0,
        fileSize: Int64 = 0,
        sharpnessScore: Float = 1.0,
        faceSummary: FaceSummary = .empty,
        classificationLabels: [String: Float] = [:],
        recognizedLines: [RecognizedTextLine] = [],
        detectedCardAspectRatios: [Double] = [],
        faceInsideCardRect: Bool = false
    ) {
        self.isScreenshotMetadata = isScreenshotMetadata
        self.hasCameraEXIF = hasCameraEXIF
        self.isPNG = isPNG
        self.imageWidth = imageWidth
        self.imageHeight = imageHeight
        self.fileSize = fileSize
        self.sharpnessScore = sharpnessScore
        self.faceSummary = faceSummary
        self.classificationLabels = classificationLabels
        self.recognizedLines = recognizedLines
        self.detectedCardAspectRatios = detectedCardAspectRatios
        self.faceInsideCardRect = faceInsideCardRect
    }
}

/// Native Apple Vision + metadata multi-bucket classifier (zero external ML models).
public enum PhotoClassifier {

    /// Bump whenever classification heuristics or thresholds change significantly so disk cache invalidates.
    /// v2: Restrict ID Photos strictly to ID cards/documents (exclude individual headshots).
    public static let classifierVersion = 2

    /// Threshold for blurry face capture quality (0...1).
    public static let blurryFaceQualityThreshold: Float = 0.25

    /// Minimum file size for the default "Large Files" bucket (10 MB decimal).
    public static let largeFileThresholdBytes: Int64 = MinSizeFilter.atLeast10MB.minimumBytes

    // MARK: - Signal keyword tables

    private static let receiptKeywords: Set<String> = [
        "subtotal", "total", "tax", "gst", "vat", "cgst", "sgst", "receipt",
        "invoice", "change", "cash", "balance", "payment", "amount", "tendered",
        "merchant", "qty", "thank you", "bill", "order"
    ]

    private static let idCardKeywords: Set<String> = [
        "passport", "license", "licence", "driving", "driver", "identity",
        "national", "government", "republic", "aadhaar", "uidai", "pan card",
        "permanent account", "income tax", "voter", "citizenship",
        "student", "college", "university", "school", "employee", "staff",
        "faculty", "badge", "campus", "enrollment", "enrolment", "roll no",
        "matric", "id card", "identity card",
        "date of birth", "dob", "expiry", "expires", "issued", "valid thru",
        "id no", "card no", "signature"
    ]

    private static let handwritingLabels: Set<String> = [
        "handwriting", "handwritten", "notebook", "whiteboard", "blackboard",
        "chalkboard", "note", "notes", "journal", "sketch", "pad", "notepad"
    ]

    private static let documentLabels: Set<String> = [
        "document", "receipt", "paper", "page", "text", "form", "letter",
        "invoice", "printed_page", "screenshot"
    ]

    // MARK: - Pure classification rules (unit-testable)

    public static func classify(signals: ClassificationSignals) -> [BucketMatch] {
        var matches: [BucketMatch] = []

        let combinedText = signals.recognizedLines.map(\.text).joined(separator: "\n").lowercased()
        let lineCount = signals.recognizedLines.count
        let avgTextConfidence: Float = lineCount > 0
            ? signals.recognizedLines.reduce(0) { $0 + $1.confidence } / Float(lineCount)
            : 0

        let maxLabel: (Set<String>) -> Float = { keywords in
            signals.classificationLabels.reduce(Float(0)) { best, entry in
                let key = entry.key.lowercased()
                let matched = keywords.contains { key.contains($0) }
                return matched ? max(best, entry.value) : best
            }
        }

        let screenshotLabelScore = signals.classificationLabels.reduce(Float(0)) { best, entry in
            entry.key.lowercased().contains("screenshot") ? max(best, entry.value) : best
        }
        let docLabelScore = maxLabel(documentLabels)
        let handwritingLabelScore = maxLabel(handwritingLabels)

        // 1. Screenshots
        var isScreenshot = false
        if signals.isScreenshotMetadata {
            isScreenshot = true
            matches.append(BucketMatch(bucket: .screenshot, confidence: 1.0, signals: ["metadata"]))
        } else if !signals.hasCameraEXIF && (screenshotLabelScore >= 0.45 || (signals.isPNG && isScreenLikeAspect(width: signals.imageWidth, height: signals.imageHeight))) {
            let confidence = max(screenshotLabelScore, 0.72)
            isScreenshot = true
            var sigs = ["no_camera_exif"]
            if screenshotLabelScore >= 0.45 { sigs.append("vision_label") }
            if signals.isPNG { sigs.append("png_screen_aspect") }
            matches.append(BucketMatch(bucket: .screenshot, confidence: confidence, signals: sigs))
        }

        // 2. ID Photos — strictly ID cards/documents (passports, licenses, college/employee/national IDs).
        // Individual portrait headshots are intentionally excluded here; use the People → Headshots filter for those.
        let hasCardAspect = signals.detectedCardAspectRatios.contains { $0 >= 1.28 && $0 <= 1.78 }
        let idKeywordHits = countKeywordHits(idCardKeywords, in: combinedText)
        let hasMRZ = combinedText.contains("p<") || combinedText.contains("<<")
        var matchedIDCard = false

        if hasCardAspect && (signals.faceInsideCardRect || idKeywordHits >= 2 || hasMRZ) {
            matchedIDCard = true
            var sigs = ["card_rect"]
            if signals.faceInsideCardRect { sigs.append("face_in_card") }
            if idKeywordHits >= 2 { sigs.append("id_keywords") }
            if hasMRZ { sigs.append("mrz") }
            let conf: Float = (signals.faceInsideCardRect && (idKeywordHits >= 1 || hasMRZ)) ? 0.92 : 0.78
            matches.append(BucketMatch(bucket: .idPhoto, confidence: conf, subtype: .idCard, signals: sigs))
        } else if idKeywordHits >= 3 || (hasMRZ && idKeywordHits >= 1) {
            matchedIDCard = true
            var sigs = ["id_keywords"]
            if hasMRZ { sigs.append("mrz") }
            matches.append(BucketMatch(bucket: .idPhoto, confidence: 0.76, subtype: .idCard, signals: sigs))
        }

        // 3. Receipts & Documents
        let receiptKeywordHits = countKeywordHits(receiptKeywords, in: combinedText)
        let priceLineCount = countPriceLines(in: signals.recognizedLines)
        let hasReceiptSignals = (receiptKeywordHits >= 2 && priceLineCount >= 1)
            || (receiptKeywordHits >= 3)
            || (priceLineCount >= 3 && lineCount >= 5)
        let hasDocumentSignals = !isScreenshot
            && !matchedIDCard
            && lineCount >= 12
            && avgTextConfidence >= 0.78
            && docLabelScore >= 0.35

        if hasReceiptSignals && !matchedIDCard {
            var sigs: [String] = []
            if receiptKeywordHits >= 2 { sigs.append("receipt_keywords") }
            if priceLineCount >= 1 { sigs.append("price_lines") }
            if docLabelScore >= 0.25 { sigs.append("doc_label") }
            let conf: Float = min(0.96, 0.55 + Float(receiptKeywordHits) * 0.1 + Float(priceLineCount) * 0.08)
            matches.append(BucketMatch(bucket: .receiptDocument, confidence: conf, signals: sigs))
        } else if hasDocumentSignals {
            matches.append(BucketMatch(bucket: .receiptDocument, confidence: 0.68, signals: ["dense_printed_text", "doc_label"]))
        }

        // 4. Handwritten Notes & Whiteboards
        let isLikelyPrintedReceiptOrID = hasReceiptSignals || matchedIDCard
        if !isScreenshot && !isLikelyPrintedReceiptOrID {
            let hasHandwritingLabel = handwritingLabelScore >= 0.35
            let hasSketchyOCR = lineCount >= 2 && lineCount <= 40 && avgTextConfidence > 0.15 && avgTextConfidence < 0.72
            let looksLikeNoteSurface = docLabelScore >= 0.25 || handwritingLabelScore >= 0.20

            if hasHandwritingLabel && (lineCount >= 1 || handwritingLabelScore >= 0.55) {
                var sigs = ["handwriting_label"]
                if lineCount >= 1 { sigs.append("ocr_text") }
                matches.append(BucketMatch(bucket: .handwrittenNote, confidence: max(handwritingLabelScore, 0.65), signals: sigs))
            } else if hasSketchyOCR && looksLikeNoteSurface {
                matches.append(BucketMatch(bucket: .handwrittenNote, confidence: 0.62, signals: ["low_conf_ocr", "paper_surface"]))
            }
        }

        // 5. Blurry / Low Quality
        let hasBlurryFace = signals.faceSummary.faceCount > 0
            && (signals.faceSummary.captureQuality ?? 1.0) < blurryFaceQualityThreshold
        let hasLowSharpness = !isScreenshot
            && signals.sharpnessScore < BlurDetector.blurrySharpnessThreshold
            && lineCount < 3

        if hasBlurryFace || hasLowSharpness {
            var sigs: [String] = []
            if hasBlurryFace { sigs.append("low_face_quality") }
            if hasLowSharpness { sigs.append("low_sharpness") }
            let conf: Float = hasBlurryFace ? 0.85 : 0.70
            matches.append(BucketMatch(bucket: .blurry, confidence: conf, signals: sigs))
        }

        // 6. Large Files
        if signals.fileSize >= largeFileThresholdBytes {
            matches.append(BucketMatch(bucket: .largeFile, confidence: 1.0, signals: ["file_size"]))
        }

        return matches
    }

    // MARK: - Single-pass Vision analysis

    /// Analyzes a single already-decoded `CGImage` and returns sharpness, face summary, and bucket matches.
    public static func analyze(
        cgImage: CGImage,
        isScreenshotMetadata: Bool,
        hasCameraEXIF: Bool,
        isPNG: Bool,
        fileSize: Int64
    ) -> (sharpnessScore: Float, faceSummary: FaceSummary, matches: [BucketMatch]) {
        autoreleasepool {
            let sharpness = BlurDetector.sharpnessScore(for: cgImage)
            let faceSummary = FaceQualityAnalyzer.analyze(cgImage: cgImage)

            let classifyRequest = VNClassifyImageRequest()
            let textRequest = VNRecognizeTextRequest()
            textRequest.recognitionLevel = .accurate
            textRequest.usesLanguageCorrection = false
            textRequest.minimumTextHeight = 0.015

            let rectRequest = VNDetectRectanglesRequest()
            rectRequest.minimumAspectRatio = 0.50
            rectRequest.maximumAspectRatio = 1.0
            rectRequest.minimumSize = 0.15
            rectRequest.maximumObservations = 3
            rectRequest.minimumConfidence = 0.65

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try? handler.perform([classifyRequest, textRequest, rectRequest])

            var labels: [String: Float] = [:]
            if let observations = classifyRequest.results {
                for obs in observations.prefix(20) where obs.confidence >= 0.15 {
                    labels[obs.identifier] = obs.confidence
                }
            }

            var lines: [ClassificationSignals.RecognizedTextLine] = []
            if let textObservations = textRequest.results {
                lines.reserveCapacity(textObservations.count)
                for obs in textObservations {
                    if let candidate = obs.topCandidates(1).first {
                        lines.append(.init(text: candidate.string, confidence: candidate.confidence))
                    }
                }
            }

            var aspectRatios: [Double] = []
            var faceInsideCard = false
            if let rects = rectRequest.results {
                for rect in rects {
                    let box = rect.boundingBox
                    guard box.width > 0, box.height > 0 else { continue }
                    let ratio = max(Double(box.width / box.height), Double(box.height / box.width))
                    aspectRatios.append(ratio)

                    if let faceRect = faceSummary.primaryFaceRect {
                        let expanded = box.insetBy(dx: -0.02, dy: -0.02)
                        if expanded.contains(CGPoint(x: faceRect.midX, y: faceRect.midY)) {
                            faceInsideCard = true
                        }
                    }
                }
            }

            let signals = ClassificationSignals(
                isScreenshotMetadata: isScreenshotMetadata,
                hasCameraEXIF: hasCameraEXIF,
                isPNG: isPNG,
                imageWidth: cgImage.width,
                imageHeight: cgImage.height,
                fileSize: fileSize,
                sharpnessScore: sharpness,
                faceSummary: faceSummary,
                classificationLabels: labels,
                recognizedLines: lines,
                detectedCardAspectRatios: aspectRatios,
                faceInsideCardRect: faceInsideCard
            )

            return (sharpness, faceSummary, classify(signals: signals))
        }
    }

    // MARK: - Helpers

    private static func isScreenLikeAspect(width: Int, height: Int) -> Bool {
        guard width > 0, height > 0 else { return false }
        let ratio = max(Double(width), Double(height)) / min(Double(width), Double(height))
        // Common Mac / iPhone / iPad display aspect ratios (4:3, 16:10, 16:9, 19.5:9)
        return (ratio >= 1.50 && ratio <= 2.25)
    }

    private static func countKeywordHits(_ keywords: Set<String>, in lowercasedText: String) -> Int {
        guard !lowercasedText.isEmpty else { return 0 }
        var hits = 0
        for keyword in keywords where lowercasedText.contains(keyword) {
            hits += 1
        }
        return hits
    }

    private static let priceRegex = try? NSRegularExpression(
        pattern: #"(?:[\$€£₹]\s*\d{1,6}(?:[.,]\d{2})?|\b\d{1,6}[.,]\d{2}\b)"#
    )

    private static func countPriceLines(in lines: [ClassificationSignals.RecognizedTextLine]) -> Int {
        guard let regex = priceRegex else { return 0 }
        var count = 0
        for line in lines {
            let range = NSRange(line.text.startIndex..., in: line.text)
            if regex.firstMatch(in: line.text, range: range) != nil {
                count += 1
            }
        }
        return count
    }
}
