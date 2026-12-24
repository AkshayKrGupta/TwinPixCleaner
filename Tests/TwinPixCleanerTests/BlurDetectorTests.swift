import CoreGraphics
import CoreImage
import Foundation
import Testing
@testable import TwinPixCleaner

@Suite("BlurDetector Tests")
struct BlurDetectorTests {

    private func makeCheckerboardCGImage(size: Int = 128, tile: Int = 8) -> CGImage {
        var pixels = [UInt8](repeating: 0, count: size * size)
        for y in 0..<size {
            for x in 0..<size {
                let isWhite = ((x / tile) + (y / tile)) % 2 == 0
                pixels[y * size + x] = isWhite ? 255 : 0
            }
        }
        let colorSpace = CGColorSpaceCreateDeviceGray()
        let provider = CGDataProvider(data: Data(pixels) as CFData)!
        return CGImage(
            width: size,
            height: size,
            bitsPerComponent: 8,
            bitsPerPixel: 8,
            bytesPerRow: size,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )!
    }

    private func blur(_ cgImage: CGImage, radius: Double) -> CGImage {
        let ciImage = CIImage(cgImage: cgImage)
        let filter = CIFilter(name: "CIGaussianBlur")!
        filter.setValue(ciImage, forKey: kCIInputImageKey)
        filter.setValue(radius, forKey: kCIInputRadiusKey)
        let context = CIContext()
        return context.createCGImage(filter.outputImage!, from: ciImage.extent)!
    }

    @Test("Sharp high-contrast image scores significantly higher than blurred copy")
    func testSharpBeatsBlurred() {
        let sharp = makeCheckerboardCGImage(size: 160, tile: 8)
        let blurred = blur(sharp, radius: 8.0)

        let sharpScore = BlurDetector.sharpnessScore(for: sharp)
        let blurredScore = BlurDetector.sharpnessScore(for: blurred)

        #expect(sharpScore > blurredScore * 5)
        #expect(sharpScore > BlurDetector.blurrySharpnessThreshold)
        #expect(blurredScore < BlurDetector.blurrySharpnessThreshold)
    }

    @Test("Tiny 2x2 image returns safe non-blurry score")
    func testTinyImageSafety() {
        let colorSpace = CGColorSpaceCreateDeviceGray()
        let data = Data([0, 255, 255, 0])
        let provider = CGDataProvider(data: data as CFData)!
        let tiny = CGImage(
            width: 2,
            height: 2,
            bitsPerComponent: 8,
            bitsPerPixel: 8,
            bytesPerRow: 2,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )!

        #expect(BlurDetector.sharpnessScore(for: tiny) == 1.0)
    }
}
