import Foundation
import C2PA

/// Layer 1 — reads C2PA Content Credentials (signed provenance manifests)
/// from an image file, fully on-device. This is the app's only citable
/// signal: the file itself declares its origin.
public enum ContentCredentialsReader {
    /// Returns the raw manifest-store JSON when the file carries Content
    /// Credentials, otherwise `nil`. No network access is performed.
    public static func manifestJSON(at fileURL: URL) -> String? {
        guard let json = try? C2PA.readFile(at: fileURL) else { return nil }
        let trimmed = json.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Parses the manifest store and extracts the tool name exactly as the
    /// file declares it, preferring `claim_generator_info[].name` and falling
    /// back to the `claim_generator` string's product prefix.
    public static func toolName(inManifestStoreJSON json: String) -> String? {
        guard let data = json.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let manifests = object["manifests"] as? [String: Any]
        else { return nil }

        let activeManifest: [String: Any]?
        if let activeID = object["active_manifest"] as? String,
           let chosen = manifests[activeID] as? [String: Any] {
            activeManifest = chosen
        } else {
            activeManifest = manifests.values.compactMap { $0 as? [String: Any] }.first
        }
        guard let manifest = activeManifest else { return nil }

        if let infos = manifest["claim_generator_info"] as? [[String: Any]] {
            for info in infos {
                if let name = info["name"] as? String, !name.isEmpty {
                    return name
                }
            }
        }
        if let claimGenerator = manifest["claim_generator"] as? String, !claimGenerator.isEmpty {
            // e.g. "c2pa-rs/0.36.0 c2pa-c/0.8.0" → "c2pa-rs"
            return claimGenerator.split(separator: "/").first.map(String.init)
        }
        return nil
    }
}
