import Foundation

/// Non-secret provider choices: the model per provider and the custom
/// service's address. Keys never come here — those live in the Keychain.
enum ProviderPreferences {
    private static let customBaseURLKey = "provider.custom.baseURL"

    private static func modelKey(_ provider: AIProvider) -> String {
        "provider.\(provider.rawValue).model"
    }

    /// The model the user typed, if any.
    static func modelOverride(
        for provider: AIProvider, in defaults: UserDefaults = .standard
    ) -> String? {
        defaults.string(forKey: modelKey(provider))
    }

    /// The model to call: the user's choice, else the provider's default.
    static func model(
        for provider: AIProvider, in defaults: UserDefaults = .standard
    ) -> String? {
        modelOverride(for: provider, in: defaults) ?? provider.defaultVisionModel
    }

    /// Blank clears the override and goes back to the default.
    static func setModel(
        _ model: String, for provider: AIProvider, in defaults: UserDefaults = .standard
    ) {
        let trimmed = model.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            defaults.removeObject(forKey: modelKey(provider))
        } else {
            defaults.set(trimmed, forKey: modelKey(provider))
        }
    }

    static func customBaseURL(in defaults: UserDefaults = .standard) -> URL? {
        defaults.string(forKey: customBaseURLKey).flatMap(normalizedBaseURL)
    }

    static func setCustomBaseURL(_ url: URL, in defaults: UserDefaults = .standard) {
        defaults.set(url.absoluteString, forKey: customBaseURLKey)
    }

    /// Accepts what people paste (`api.example.com/v1`, or the full
    /// `…/chat/completions` address) and returns the base URL. HTTPS only:
    /// the request carries the user's key and photo.
    static func normalizedBaseURL(_ input: String) -> URL? {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.contains("://") { text = "https://" + text }
        guard var components = URLComponents(string: text),
              components.scheme?.lowercased() == "https",
              let host = components.host, !host.isEmpty,
              components.user == nil, components.password == nil
        else { return nil }
        components.scheme = "https"
        components.query = nil
        components.fragment = nil
        var path = components.path
        while path.hasSuffix("/") { path.removeLast() }
        if path.hasSuffix("/chat/completions") {
            path.removeLast("/chat/completions".count)
        }
        components.path = path
        return components.url
    }
}
