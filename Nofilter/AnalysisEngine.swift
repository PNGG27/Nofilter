import Foundation
import UIKit

/// Combines the three signal layers into the verdict block's single reading.
/// Merge contract (design §8.3): provenance found takes precedence and is
/// never downgraded by an estimate; official external detection of OpenAI
/// provenance counts as provenance; a detected SynthID watermark is strong
/// evidence; otherwise the visual estimate sets the band, and its distance
/// from the midpoint sets the confidence word.
enum AnalysisEngine {
    static func analyze(
        record: ScanRecord,
        storedPhoto: UIImage,
        importedToolName: String?,
        importedMetadataHints: [String]
    ) -> ScanReport {
        let origin: OriginSignal
        switch record.source {
        case .cameraCapture:
            origin = OriginSignal(kind: .cameraCapture, toolName: nil, metadataHints: [])
        case .library, .bundledSample:
            if let tool = importedToolName {
                origin = OriginSignal(kind: .contentCredentials, toolName: tool, metadataHints: importedMetadataHints)
            } else {
                origin = OriginSignal(kind: .noCredentials, toolName: nil, metadataHints: importedMetadataHints)
            }
        }

        let visualResult = VisualAnalyzer.analyze(image: storedPhoto)
        let visual = VisualSignal(
            score: visualResult.score,
            observations: visualResult.observations.map(\.rawValue),
            failureText: nil
        )

        let verdict = combinedVerdict(origin: origin, visual: visual, externals: []).verdict
        return ScanReport(origin: origin, visual: visual, external: nil, externalResults: [], verdict: verdict)
    }

    /// The combined reading after any external results arrive. Only OFFICIAL
    /// provenance evidence (which only the provider offering an official
    /// check can produce) may move the verdict; vision opinions are
    /// row-level signals and never override the citable origin.
    static func combinedVerdict(
        origin: OriginSignal,
        visual: VisualSignal,
        externals: [ExternalSignal]
    ) -> (verdict: Verdict, confidence: ConfidenceLevel) {
        // 1. On-device provenance is citable and wins outright.
        if origin.kind == .contentCredentials, let tool = origin.toolName {
            return (.provenanceFound(tool: tool), .high)
        }
        let completed = externals.filter { $0.status == .completed }
        // 2. Official external verification of provenance is provenance-grade
        // too (it validated the issuer).
        if let official = completed.first(where: { $0.officialC2PADetected == true }),
           let model = official.officialC2PAModel {
            return (.provenanceFound(tool: model), .high)
        }
        // 3. An officially detected SynthID watermark is strong evidence.
        if completed.contains(where: { $0.officialSynthIDDetection == true }) {
            return (.strongAISignals, .high)
        }
        // 4. Otherwise the visual estimate sets the band and the confidence.
        // Bands require positive AI-leaning evidence: a photo with no
        // indicators (or only natural-texture evidence) must read as
        // "no AI signals found", never as a faint accusation.
        let verdict: Verdict
        switch visual.score {
        case 0.72...:
            verdict = .strongAISignals
        case 0.58..<0.72:
            verdict = .someAISignals
        default:
            verdict = .noAISignals
        }
        return (verdict, ConfidenceLevel(distanceFromMidpoint: abs(visual.score - 0.5)))
    }
}
