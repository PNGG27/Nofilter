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
    case xai
    case mistral
    case openrouter
    /// Any other service that speaks the OpenAI chat-completions format, at
    /// an address the user types in Settings.
    case custom

    var id: String { rawValue }

    /// The product name people know, used as-is in both languages. The
    /// custom provider is named by its host, so the consent sheet always
    /// says where the photo is really going.
    var displayName: String {
        switch self {
        case .openai: "OpenAI"
        case .anthropic: "Claude"
        case .google: "Gemini"
        case .xai: "Grok"
        case .mistral: "Mistral"
        case .openrouter: "OpenRouter"
        case .custom:
            ProviderPreferences.customBaseURL()?.host()
                ?? String(localized: "settings.provider.custom")
        }
    }

    /// Only OpenAI exposes an official Content Provenance check.
    var supportsOfficialProvenance: Bool { self == .openai }

    /// Keychain account for this provider's key. OpenAI keeps the original
    /// account name so keys saved before 1.0 keep working.
    var keychainAccount: String { "\(rawValue)-api-key" }

    /// Where to get a key; nil when only the user knows (custom service).
    var keyPageURL: URL? {
        switch self {
        case .openai: URL(string: "https://platform.openai.com/api-keys")
        case .anthropic: URL(string: "https://console.anthropic.com/settings/keys")
        case .google: URL(string: "https://aistudio.google.com/apikey")
        case .xai: URL(string: "https://console.x.ai")
        case .mistral: URL(string: "https://console.mistral.ai/api-keys")
        case .openrouter: URL(string: "https://openrouter.ai/settings/keys")
        case .custom: nil
        }
    }

    /// Default vision model per provider (checked 2026-12-22 against each
    /// provider's published documentation). The user can replace it in
    /// Settings; the custom provider has no default.
    var defaultVisionModel: String? {
        switch self {
        case .openai: "gpt-6.1-terra"
        case .anthropic: "claude-haiku-5-5"
        case .google: "gemini-3.5-flash-lite"
        case .xai: "grok-4.7"
        case .mistral: "mistral-small-latest"
        case .openrouter: "openrouter/auto"
        case .custom: nil
        }
    }
}
