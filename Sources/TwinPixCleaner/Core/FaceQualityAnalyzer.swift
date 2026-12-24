import Foundation
import CoreGraphics
import Vision
import Photos

/// Serializable normalized rectangle in Vision coordinate space (bottom-left origin, 0...1).
public struct NormalizedRect: Codable, Equatable, Sendable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public init(_ rect: CGRect) {
        self.x = Double(rect.origin.x)
        self.y = Double(rect.origin.y)
        self.width = Double(rect.size.width)
        self.height = Double(rect.size.height)
    }

    public var cgRect: CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }

    public var midX: Double { x + width / 2.0 }
    public var midY: Double { y + height / 2.0 }
    public var area: Double { max(0, width) * max(0, height) }
}

/// Lightweight, serializable face summary for both Smart Cleanup filters and duplicate selection.
public struct FaceSummary: Codable, Equatable, Sendable {
    public let faceCount: Int
    /// Average Vision face capture quality (`0.0...1.0`) when available.
    public let captureQuality: Float?
    /// True when the image matches a single centered, upright passport-style headshot.
    public let isPassportHeadshot: Bool
    /// Normalized bounding box of the largest detected face (Vision coordinates).
    public let primaryFaceRect: NormalizedRect?

    public static let empty = FaceSummary(
        faceCount: 0,
        captureQuality: nil,
        isPassportHeadshot: false,
        primaryFaceRect: nil
    )

    public init(
        faceCount: Int,
        captureQuality: Float?,
        isPassportHeadshot: Bool,
        primaryFaceRect: NormalizedRect? = nil
    ) {
        self.faceCount = max(0, faceCount)
        self.captureQuality = captureQuality
        self.isPassportHeadshot = isPassportHeadshot
        self.primaryFaceRect = primaryFaceRect
    }
}

/// Pure Apple Vision face detection & capture-quality helper (no external models).
public enum FaceQualityAnalyzer {

    /// Maximum border luminance standard deviation (0...1 scale) considered a clean/uniform headshot background.
    static let headshotMaxBorderStdDev: Double = 0.22

    /// Pure geometry test for passport/ID-style headshots so rules are unit-testable without real images.
    public static func isPassportHeadshot(
        faceCount: Int,
        primaryFace: NormalizedRect?,
        rollRadians: Double? = nil,
        borderStdDev: Double? = nil
    ) -> Bool {
        guard faceCount == 1, let face = primaryFace else { return false }

        // Face height should occupy a clear portrait proportion of the frame
        guard face.height >= 0.14 && face.height <= 0.62 else { return false }

        // Horizontally centered and positioned in the upper-middle portrait zone (Vision bottom-left origin)
        guard face.midX >= 0.30 && face.midX <= 0.70 else { return false }
        guard face.midY >= 0.34 && face.midY <= 0.80 else { return false }

        // Roughly upright head pose (within ~15°) when roll is reported
        if let roll = rollRadians, abs(roll) > 0.26 {
            return false
        }

        // Uniform background check when pixel border statistics are available
        if let stdDev = borderStdDev, stdDev > headshotMaxBorderStdDev {
            return false
        }

        return true
    }

    /// Runs Vision face detection and capture-quality scoring on an already-decoded image.
    public static func analyze(cgImage: CGImage) -> FaceSummary {
        autoreleasepool {
            let faceRectRequest = VNDetectFaceRectanglesRequest()
            let detectHandler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try detectHandler.perform([faceRectRequest])
            } catch {
                return .empty
            }

            guard let faces = faceRectRequest.results, !faces.isEmpty else {
                return .empty
            }

            let primaryObservation = faces.max(by: {
                ($0.boundingBox.width * $0.boundingBox.height) < ($1.boundingBox.width * $1.boundingBox.height)
            })
            let primaryRect = primaryObservation.map { NormalizedRect($0.boundingBox) }

            // Only invoke capture-quality scoring when at least one face was detected.
            var averageQuality: Float? = nil
            let qualityRequest = VNDetectFaceCaptureQualityRequest()
            qualityRequest.inputFaceObservations = faces
            let qualityHandler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            if (try? qualityHandler.perform([qualityRequest])) != nil,
               let scoredFaces = qualityRequest.results {
                let scores = scoredFaces.compactMap { $0.faceCaptureQuality }
                if !scores.isEmpty {
                    averageQuality = scores.reduce(0, +) / Float(scores.count)
                }
            }

            let rollRadians = primaryObservation?.roll?.doubleValue
            let borderStdDev = faces.count == 1 ? borderLuminanceStdDev(in: cgImage) : nil
            let headshot = isPassportHeadshot(
                faceCount: faces.count,
                primaryFace: primaryRect,
                rollRadians: rollRadians,
                borderStdDev: borderStdDev
            )

            return FaceSummary(
                faceCount: faces.count,
                captureQuality: averageQuality,
                isPassportHeadshot: headshot,
                primaryFaceRect: primaryRect
            )
        }
    }

    /// Convenience helper for duplicate quality evaluation (decodes a local thumbnail if needed).
    public static func evaluateFaceQuality(url: URL, maxPixel: Int = AppConstants.Scan.featurePrintMaxPixelSize) -> Float? {
        guard let cgImage = decodeThumbnail(for: url, maxPixel: maxPixel) else {
            return nil
        }
        return analyze(cgImage: cgImage).captureQuality
    }

    /// Decodes a local-only thumbnail for either filesystem or `photos://` URLs without triggering iCloud downloads.
    static func decodeThumbnail(for url: URL, maxPixel: Int) -> CGImage? {
        if url.scheme == "photos" {
            guard let asset = PhotosAssetURL.asset(from: url) else { return nil }
            let options = PHImageRequestOptions()
            options.isSynchronous = true
            options.deliveryMode = .highQualityFormat
            options.resizeMode = .fast
            options.isNetworkAccessAllowed = false

            var resultImage: CGImage?
            PHImageManager.default().requestImage(
                for: asset,
                targetSize: CGSize(width: maxPixel, height: maxPixel),
                contentMode: .aspectFit,
                options: options
            ) { image, info in
                let isInCloud = (info?[PHImageResultIsInCloudKey] as? Bool) ?? false
                if isInCloud { return }
                resultImage = image?.cgImage(forProposedRect: nil, context: nil, hints: nil)
            }
            return resultImage
        }
        return FeaturePrintEngine.decodeThumbnail(url: url, maxPixel: maxPixel)
    }

    /// Estimates border luminance standard deviation (0...1) from upper-left/upper-right/top-edge samples
    /// to detect clean studio/wall backgrounds typical of passport photos.
    static func borderLuminanceStdDev(in cgImage: CGImage) -> Double? {
        let targetWidth = 48
        let targetHeight = 48
        let colorSpace = CGColorSpaceCreateDeviceGray()
        var pixels = [UInt8](repeating: 0, count: targetWidth * targetHeight)
        let drawn = pixels.withUnsafeMutableBytes { rawBuffer -> Bool in
            guard let baseAddress = rawBuffer.baseAddress,
                  let context = CGContext(
                    data: baseAddress,
                    width: targetWidth,
                    height: targetHeight,
                    bitsPerComponent: 8,
                    bytesPerRow: targetWidth,
                    space: colorSpace,
                    bitmapInfo: CGImageAlphaInfo.none.rawValue
                  ) else {
                return false
            }
            context.interpolationQuality = .low
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: targetWidth, height: targetHeight))
            return true
        }
        guard drawn else { return nil }

        // Sample top band and left/right upper side bands (avoids shoulders at bottom).
        var samples: [Double] = []
        samples.reserveCapacity(targetWidth * 4 + targetHeight * 2)
        for y in 0..<4 {
            for x in 0..<targetWidth {
                samples.append(Double(pixels[y * targetWidth + x]) / 255.0)
            }
        }
        for y in 4..<(targetHeight * 2 / 3) {
            for x in 0..<3 {
                samples.append(Double(pixels[y * targetWidth + x]) / 255.0)
                samples.append(Double(pixels[y * targetWidth + (targetWidth - 1 - x)]) / 255.0)
            }
        }

        guard !samples.isEmpty else { return nil }
        let mean = samples.reduce(0, +) / Double(samples.count)
        let variance = samples.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(samples.count)
        return sqrt(variance)
    }
}
