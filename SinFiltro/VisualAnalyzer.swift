import Foundation
import Accelerate
import CoreGraphics
import UIKit

/// Layer 2 — fully on-device visual analysis. v1 computes basic artifact
/// statistics (smoothness, local-variance uniformity, JPEG blockiness) and
/// calibrates them into one likelihood score. This is a good-enough v1
/// signal per the brief; a reputable open detector converted to Core ML is
/// the documented accuracy follow-up.
enum VisualAnalyzer {
    struct Result {
        let score: Double
        let observations: [VisualObservation]
    }

    /// Observation identifiers — views map them to localized plain language.
    enum VisualObservation: String, Codable {
        case unusuallySmooth = "obs.unusuallySmooth"
        case veryUniformTexture = "obs.veryUniformTexture"
        case strongJPEGGrid = "obs.strongJPEGGrid"
        case naturalTexture = "obs.naturalTexture"
    }

    static func analyze(image: UIImage) -> Result {
        guard let cgImage = image.cgImage else {
            return Result(score: 0.5, observations: [])
        }
        let luma = downsampledLuminance(cgImage: cgImage, side: 512)
        guard !luma.pixels.isEmpty else {
            return Result(score: 0.5, observations: [])
        }

        var observations: [VisualObservation] = []
        var evidence: Double = 0

        // 1. High-frequency residual energy: AI-generated photos tend to be
        // unusually smooth relative to camera captures.
        let smoothness = residualEnergy(luma)
        if smoothness < 0.004 {
            evidence += 0.30
            observations.append(.unusuallySmooth)
        } else if smoothness > 0.012 {
            evidence -= 0.10
            observations.append(.naturalTexture)
        }

        // 2. Local variance uniformity: generator output often has very even
        // texture statistics across regions.
        if localVarianceUniformity(luma) > 0.86 {
            evidence += 0.25
            observations.append(.veryUniformTexture)
        }

        // 3. JPEG grid blockiness: strong 8×8 periodicity usually means
        // recompression (screenshots, social apps). Context only — it says
        // nothing about AI by itself, so it never moves the score.
        if jpegBlockiness(luma) > 0.5 {
            observations.append(.strongJPEGGrid)
        }

        let score = min(max(0.5 + evidence, 0), 1)
        return Result(score: score, observations: observations)
    }

    // MARK: - Metrics

    private struct Luma {
        let pixels: [Float]
        let width: Int
        let height: Int
    }

    private static func downsampledLuminance(cgImage: CGImage, side: Int) -> Luma {
        let srcWidth = cgImage.width
        let srcHeight = cgImage.height
        guard srcWidth > 0, srcHeight > 0 else { return Luma(pixels: [], width: 0, height: 0) }
        let scale = min(Double(side) / Double(srcWidth), Double(side) / Double(srcHeight), 1)
        let targetW = max(1, Int(Double(srcWidth) * scale))
        let targetH = max(1, Int(Double(srcHeight) * scale))

        guard let context = CGContext(
            data: nil,
            width: targetW,
            height: targetH,
            bitsPerComponent: 8,
            bytesPerRow: targetW,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else { return Luma(pixels: [], width: 0, height: 0) }

        context.interpolationQuality = .medium
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: targetW, height: targetH))
        guard let data = context.data else { return Luma(pixels: [], width: 0, height: 0) }
        let buffer = data.bindMemory(to: UInt8.self, capacity: targetW * targetH)
        let pixels = (0..<targetW * targetH).map { Float(buffer[$0]) / 255.0 }
        return Luma(pixels: pixels, width: targetW, height: targetH)
    }

    /// Mean absolute Laplacian response — high means detailed/textured.
    private static func residualEnergy(_ luma: Luma) -> Double {
        guard luma.width > 2, luma.height > 2 else { return 0.008 }
        var sum: Float = 0
        var count: Float = 0
        for y in 1..<(luma.height - 1) {
            for x in 1..<(luma.width - 1) {
                let i = y * luma.width + x
                let laplacian = 4 * luma.pixels[i]
                    - luma.pixels[i - 1] - luma.pixels[i + 1]
                    - luma.pixels[i - luma.width] - luma.pixels[i + luma.width]
                sum += abs(laplacian)
                count += 1
            }
        }
        return count > 0 ? Double(sum / count) : 0.008
    }

    /// 1 − (coefficient of variation of 16×16-block variances): near 1 means
    /// texture statistics are strikingly even across the image.
    private static func localVarianceUniformity(_ luma: Luma) -> Double {
        let block = 16
        guard luma.width >= block, luma.height >= block else { return 0 }
        var variances: [Float] = []
        var y = 0
        while y + block <= luma.height {
            var x = 0
            while x + block <= luma.width {
                var mean: Float = 0
                for dy in 0..<block {
                    let row = (y + dy) * luma.width + x
                    for dx in 0..<block { mean += luma.pixels[row + dx] }
                }
                mean /= Float(block * block)
                var variance: Float = 0
                for dy in 0..<block {
                    let row = (y + dy) * luma.width + x
                    for dx in 0..<block {
                        let d = luma.pixels[row + dx] - mean
                        variance += d * d
                    }
                }
                variances.append(variance / Float(block * block))
                x += block
            }
            y += block
        }
        guard variances.count > 1 else { return 0 }
        let mean = variances.reduce(0, +) / Float(variances.count)
        guard mean > 0 else { return 1 } // perfectly flat image = maximally uniform
        let squaredDiffs = variances.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }
        let cv = sqrt(squaredDiffs / Float(variances.count)) / mean
        return Double(max(0, 1 - cv))
    }

    /// Strength of 8-pixel-period seams (JPEG block artifacts): mean absolute
    /// column difference at block boundaries vs interior columns.
    private static func jpegBlockiness(_ luma: Luma) -> Double {
        guard luma.width > 9, luma.height > 1 else { return 0 }
        var boundary: Float = 0
        var boundaryCount: Float = 0
        var interior: Float = 0
        var interiorCount: Float = 0
        for y in 0..<luma.height {
            for x in 1..<luma.width {
                let d = abs(luma.pixels[y * luma.width + x] - luma.pixels[y * luma.width + x - 1])
                if x % 8 == 0 {
                    boundary += d
                    boundaryCount += 1
                } else {
                    interior += d
                    interiorCount += 1
                }
            }
        }
        guard boundaryCount > 0, interiorCount > 0, interior > 0 else { return 0 }
        let ratio = (boundary / boundaryCount) / (interior / interiorCount)
        return Double(max(0, min(ratio - 1, 1)))
    }
}
