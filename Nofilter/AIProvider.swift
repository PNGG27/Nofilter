import Foundation

/// External second-opinion providers. Requests go directly from the phone to
/// each provider with the user's own key; nothing passes through a server of
/// ours. Only OpenAI offers an official provenance check; the others give a
/// vision-model opinion — one more signal with its confidence, never a
/// verdict.
enum AIProvider: String, CaseIterable, Codable, Identifiable {
    case openai
    case anthropic
    case google

    var id: String { rawValue }

    /// The product name people know, used as-is in both languages.
    var displayName: String {
        switch self {
        case .openai: "OpenAI"
        case .anthropic: "Claude"
        case .google: "Gemini"
        }
    }

    /// Only OpenAI exposes an official Content Provenance check.
    var supportsOfficialProvenance: Bool { self == .openai }

    /// Keychain account for this provider's key. OpenAI keeps the original
    /// account name so keys saved before 1.0 keep working.
    var keychainAccount: String { "\(rawValue)-api-key" }

    var keyPageURL: URL {
        switch self {
        case .openai: URL(string: "https://platform.openai.com/api-keys")!
        case .anthropic: URL(string: "https://console.anthropic.com/settings/keys")!
        case .google: URL(string: "https://aistudio.google.com/apikey")!
        }
    }

    /// Current cost-effective vision model per provider (checked 2026-12-22
    /// against each provider's published model lists).
    var visionModel: String {
        switch self {
        case .openai: "gpt-6.1-terra"
        case .anthropic: "claude-haiku-5-5"
        case .google: "gemini-3.5-flash-lite"
        }
    }
}
