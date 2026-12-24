import Foundation
import CoreGraphics
import Accelerate

/// Fast on-device sharpness estimator using discrete Laplacian variance on downscaled grayscale luminance.
public enum BlurDetector {

    /// Normalized variance below this threshold indicates a blurry/soft image.
    public static let blurrySharpnessThreshold: Float = 0.0022

    /// Max dimension used when computing sharpness so cost stays <1 ms per photo.
    public static let analysisMaxDimension: Int = 320

    /// Computes a normalized Laplacian variance sharpness score (`>= 0`).
    /// Higher values mean sharper edges; values below `blurrySharpnessThreshold` indicate blur.
    /// Tiny images (< 3×3) return `1.0` so small icons are never falsely flagged as blurry.
    public static func sharpnessScore(for cgImage: CGImage) -> Float {
        let srcW = cgImage.width
        let srcH = cgImage.height
        guard srcW >= 3, srcH >= 3 else { return 1.0 }

        let scale = min(1.0, Double(analysisMaxDimension) / Double(max(srcW, srcH)))
        let width = max(3, Int((Double(srcW) * scale).rounded()))
        let height = max(3, Int((Double(srcH) * scale).rounded()))

        var gray = [UInt8](repeating: 0, count: width * height)
        let colorSpace = CGColorSpaceCreateDeviceGray()
        let ok = gray.withUnsafeMutableBytes { raw -> Bool in
            guard let base = raw.baseAddress,
                  let context = CGContext(
                    data: base,
                    width: width,
                    height: height,
                    bitsPerComponent: 8,
                    bytesPerRow: width,
                    space: colorSpace,
                    bitmapInfo: CGImageAlphaInfo.none.rawValue
                  ) else {
                return false
            }
            context.interpolationQuality = .medium
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard ok else { return 1.0 }

        // Compute normalized [0, 1] float luminance buffer
        var floats = [Float](repeating: 0, count: width * height)
        vDSP_vfltu8(gray, 1, &floats, 1, vDSP_Length(gray.count))
        var scaleDivisor: Float = 255.0
        vDSP_vsdiv(floats, 1, &scaleDivisor, &floats, 1, vDSP_Length(floats.count))

        // Discrete 3x3 Laplacian response over interior pixels:
        // L(x, y) = top + bottom + left + right - 4 * center
        let interiorCount = (width - 2) * (height - 2)
        guard interiorCount > 0 else { return 1.0 }

        var sum: Double = 0
        var sumSq: Double = 0

        for y in 1..<(height - 1) {
            let row = y * width
            let topRow = (y - 1) * width
            let botRow = (y + 1) * width
            for x in 1..<(width - 1) {
                let center = floats[row + x]
                let lap = Double(
                    floats[topRow + x]
                    + floats[botRow + x]
                    + floats[row + x - 1]
                    + floats[row + x + 1]
                    - 4.0 * center
                )
                sum += lap
                sumSq += lap * lap
            }
        }

        let n = Double(interiorCount)
        let mean = sum / n
        let variance = max(0, (sumSq / n) - (mean * mean))
        return Float(variance)
    }
}
