import Foundation
import Testing
@testable import Nofilter

/// Merge-logic contract (design §8.3): provenance wins and is never
/// downgraded; official external C2PA detection is provenance-grade; a
/// detected SynthID watermark is strong evidence; otherwise the visual
/// estimate sets the band and the confidence word.
struct VerdictMergeTests {
    private func origin(_ kind: OriginSignal.Kind, tool: String? = nil) -> OriginSignal {
        OriginSignal(kind: kind, toolName: tool, metadataHints: [])
    }

    private func visual(_ score: Double) -> VisualSignal {
        VisualSignal(score: score, observations: [], failureText: nil)
    }

    private func external(
        c2pa: Bool? = nil, c2paModel: String? = nil, synthID: Bool? = nil,
        status: ExternalSignal.Status = .completed,
        provider: AIProvider? = .openai
    ) -> ExternalSignal {
        ExternalSignal(
            status: status, provider: provider, summary: nil, confidenceWord: nil,
            errorText: nil,
            officialC2PADetected: c2pa, officialC2PAModel: c2paModel,
            officialSynthIDDetection: synthID
        )
    }

    private func externals(_ signals: ExternalSignal...) -> [ExternalSignal] {
        signals
    }

    @Test
    func onDeviceProvenanceWinsAndIsNeverDowngraded() {
        let o = origin(.contentCredentials, tool: "DALL·E 3")
        // Even a failed external check and a low visual score must not
        // downgrade the citable provenance state.
        let failed = external(c2pa: nil, synthID: nil, status: .failed)
        let merged = AnalysisEngine.combinedVerdict(origin: o, visual: visual(0.1), externals: externals(failed))
        guard case .provenanceFound(let tool) = merged.verdict else {
            Issue.record("expected provenanceFound, got \(merged.verdict)")
            return
        }
        #expect(tool == "DALL·E 3")
        #expect(merged.confidence == .high)
    }

    @Test
    func officialExternalC2PAIsProvenanceGrade() {
        let merged = AnalysisEngine.combinedVerdict(
            origin: origin(.noCredentials),
            visual: visual(0.2),
            externals: externals(external(c2pa: true, c2paModel: "gpt-image"))
        )
        guard case .provenanceFound(let tool) = merged.verdict else {
            Issue.record("expected provenanceFound, got \(merged.verdict)")
            return
        }
        #expect(tool == "gpt-image")
    }

    @Test
    func detectedSynthIDIsStrongSignals() {
        let merged = AnalysisEngine.combinedVerdict(
            origin: origin(.noCredentials),
            visual: visual(0.1),
            externals: externals(external(synthID: true))
        )
        #expect(merged.verdict == .strongAISignals)
        #expect(merged.confidence == .high)
    }

    @Test
    func externalNotDetectedDoesNotFabricateSignals() {
        let merged = AnalysisEngine.combinedVerdict(
            origin: origin(.noCredentials),
            visual: visual(0.4),
            externals: externals(external(c2pa: false, synthID: false))
        )
        #expect(merged.verdict == .noAISignals)
    }

    @Test
    func visualBandsRequirePositiveEvidence() {
        // No indicators (neutral 0.5) and natural-texture evidence (0.4)
        // must read no-signals; only real AI-leaning evidence crosses the
        // bands.
        #expect(AnalysisEngine.combinedVerdict(origin: origin(.cameraCapture), visual: visual(0.5), externals: []).verdict == .noAISignals)
        #expect(AnalysisEngine.combinedVerdict(origin: origin(.cameraCapture), visual: visual(0.4), externals: []).verdict == .noAISignals)
        #expect(AnalysisEngine.combinedVerdict(origin: origin(.cameraCapture), visual: visual(0.6), externals: []).verdict == .someAISignals)
        #expect(AnalysisEngine.combinedVerdict(origin: origin(.cameraCapture), visual: visual(0.9), externals: []).verdict == .strongAISignals)
    }

    @Test
    func confidenceFollowsDistanceFromMidpoint() {
        #expect(AnalysisEngine.combinedVerdict(origin: origin(.cameraCapture), visual: visual(0.52), externals: []).confidence == .low)
        #expect(AnalysisEngine.combinedVerdict(origin: origin(.cameraCapture), visual: visual(0.75), externals: []).confidence == .medium)
        #expect(AnalysisEngine.combinedVerdict(origin: origin(.cameraCapture), visual: visual(0.95), externals: []).confidence == .high)
    }
}
