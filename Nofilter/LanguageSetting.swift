import Foundation

/// In-app language choice (1.0): system, English, or Spanish. Stored as a
/// standard local preference (plus the system's own per-app language
/// override) and applied on the next launch — everything switches together,
/// never a half-applied state. Never leaves the device.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case en
    case es

    var id: String { rawValue }

    var appleLanguagesValue: [String]? {
        switch self {
        case .system: nil
        case .en: ["en"]
        case .es: ["es"]
        }
    }
}

enum LanguageSetting {
    static let defaultsKey = "appLanguage"
    private static let appleLanguagesKey = "AppleLanguages"

    /// The chosen language as stored (what the picker shows).
    static var stored: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: defaultsKey) ?? "") ?? .system
    }

    /// The language the app actually resolved with at launch, derived from
    /// the system's real resolution (not the stored preference).
    static func markApplied() -> AppLanguage {
        let code = Locale.preferredLanguages.first
            .flatMap { Locale(identifier: $0).language.languageCode?.identifier }
        let applied: AppLanguage
        switch code {
        case "es": applied = .es
        case "en": applied = .en
        default: applied = .system
        }
        UserDefaults.standard.set(applied.rawValue, forKey: appliedKey)
        return applied
    }

    static let appliedKey = "appLanguageApplied"

    static var applied: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: appliedKey) ?? "") ?? .system
    }

    static func save(_ language: AppLanguage) {
        UserDefaults.standard.set(language.rawValue, forKey: defaultsKey)
        if let value = language.appleLanguagesValue {
            UserDefaults.standard.set(value, forKey: appleLanguagesKey)
        } else {
            UserDefaults.standard.removeObject(forKey: appleLanguagesKey)
        }
    }
}
