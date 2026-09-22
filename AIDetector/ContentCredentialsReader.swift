import Foundation
import C2PA

/// Reads C2PA Content Credentials (signed provenance manifests) from an image
/// file, fully on-device. This is the app's layer-1 provenance signal.
///
/// Spike scope: any read failure — including "file carries no manifest" —
/// surfaces as `nil`. Production work must split "no credentials present"
/// from "credentials present but invalid/untrusted" before the result screen
/// makes citable statements.
public enum ContentCredentialsReader {
    /// Returns the raw manifest-store JSON when the file carries Content
    /// Credentials, otherwise `nil`. No network access is performed.
    public static func manifestJSON(at fileURL: URL) -> String? {
        guard let json = try? C2PA.readFile(at: fileURL) else { return nil }
        let trimmed = json.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
