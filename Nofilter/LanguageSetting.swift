import Foundation

/// In-app language choice (1.0): system, English, or Spanish. Stored as a
/// standard local preference; never leaves the device.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case en
    case es

    var id: String { rawValue }

    /// The locale the UI resolves against, or nil to follow the system.
    var locale: Locale? {
        switch self {
        case .system: nil
        case .en: Locale(identifier: "en")
        case .es: Locale(identifier: "es")
        }
    }
}

/// Resolution for the language picker: strings resolve against the chosen
/// language's lproj bundle, so the change applies immediately without a
/// restart. SwiftUI views additionally receive the matching locale.
enum LanguageSetting {
    static let defaultsKey = "appLanguage"

    static var stored: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: defaultsKey) ?? "") ?? .system
    }

    static func save(_ language: AppLanguage) {
        if language == .system {
            UserDefaults.standard.removeObject(forKey: defaultsKey)
        } else {
            UserDefaults.standard.set(language.rawValue, forKey: defaultsKey)
        }
    }

    /// The bundle UI strings resolve against: the chosen language's lproj,
    /// or the main bundle when following the system.
    static var bundle: Bundle {
        guard let id = stored.locale?.identifier,
              let path = Bundle.main.path(forResource: id, ofType: "lproj"),
              let lproj = Bundle(path: path)
        else { return .main }
        return lproj
    }
}

/// Localization helper: every UI string goes through here so the in-app
/// language picker applies instantly, everywhere.
func L(_ key: String.LocalizationValue) -> String {
    String(localized: key, bundle: LanguageSetting.bundle)
}
