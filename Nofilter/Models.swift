import Foundation

/// A saved check ("escaneo"): the photo, when it was analyzed, and the
/// signals the app found. Persisted on-device only.
struct ScanRecord: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    var createdAt: Date
    /// How the photo entered the app; drives the Origen row's inline hint.
    var source: ScanSource
    /// Fully analyzed report. `nil` while the first analysis is running.
    var report: ScanReport?
}

enum ScanSource: String, Codable {
    case cameraCapture
    case library
    case bundledSample
}

/// The three signal layers plus the merged reading shown in the verdict block.
struct ScanReport: Codable, Equatable, Hashable {
    var origin: OriginSignal
    var visual: VisualSignal
    var external: ExternalSignal?
    /// Combined reading; recomputed whenever any signal updates.
    var verdict: Verdict
}

/// Layer 1 — provenance. The only citable layer.
struct OriginSignal: Codable, Equatable, Hashable {
    enum Kind: String, Codable {
        /// File carries Content Credentials naming its tool.
        case contentCredentials
        /// No credentials found (imported photo).
        case noCredentials
        /// Photo taken with this device's camera; metadata describes the
        /// camera, not the subject.
        case cameraCapture
    }

    var kind: Kind
    /// Tool name exactly as declared in the file's Content Credentials.
    var toolName: String?
    /// EXIF/XMP hints found in the file (plain strings for the detail view).
    var metadataHints: [String]
}

/// Layer 2 — on-device visual analysis. A calibrated estimate, never proof.
struct VisualSignal: Codable, Equatable, Hashable {
    /// Calibrated AI-likelihood score in 0...1. Never shown raw in the UI;
    /// maps to the verdict level and the confidence word.
    var score: Double
    /// Plain-language observations the score keyed on (localized keys are
    /// resolved by the view; these are stable identifiers).
    var observations: [String]
    /// Human-readable note when analysis could not complete.
    var failureText: String?
}

/// Layer 3 — the opt-in external second opinion.
struct ExternalSignal: Codable, Equatable, Hashable {
    enum Status: String, Codable {
        case running
        case completed
        case failed
    }

    var status: Status
    /// One-line result from the provider, in the provider's own terms.
    var summary: String?
    /// Provider-side confidence wording, when the provider gives one.
    var confidenceWord: String?
    /// Error detail for the row's retry state.
    var errorText: String?
    /// Official provenance-check findings, machine-readable for the merge.
    var officialC2PADetected: Bool?
    var officialC2PAModel: String?
    /// `nil` = the check did not apply or could not run.
    var officialSynthIDDetection: Bool?
}

enum Verdict: Codable, Equatable, Hashable {
    /// Provenance found — the citable state. Never downgraded by estimates.
    case provenanceFound(tool: String)
    case strongAISignals
    case someAISignals
    case noAISignals

    /// Confidence meter shown only for estimate-based verdicts (§8.3).
    var usesConfidenceMeter: Bool {
        switch self {
        case .provenanceFound: return false
        case .strongAISignals, .someAISignals, .noAISignals: return true
        }
    }
}

enum ConfidenceLevel: String, Codable {
    case low, medium, high

    init(distanceFromMidpoint: Double) {
        switch distanceFromMidpoint {
        case ..<0.17: self = .low
        case ..<0.33: self = .medium
        default: self = .high
        }
    }
}
