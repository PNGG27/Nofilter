import Foundation
import Testing
@testable import SinFiltro

/// Spike proof for the C2PA layer: the official CAI Swift SDK (c2pa-swift)
/// compiles in this project and reads Content Credentials from a real
/// signed image, fully offline, while a plain image yields no credentials.
struct C2PASpikeTests {
    private final class BundleToken {}

    private static func testResource(_ name: String, _ ext: String) throws -> URL {
        try #require(Bundle(for: BundleToken.self).url(forResource: name, withExtension: ext))
    }

    @Test
    func signedImageExposesReadableManifestStore() throws {
        let url = try Self.testResource("c2pa-sample-ca", "jpg")
        let json = try #require(ContentCredentialsReader.manifestJSON(at: url))
        let object = try #require(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        // A manifest store exposes its manifests and marks the active one.
        #expect(object["manifests"] != nil)
        #expect(object["active_manifest"] != nil)
    }

    @Test
    func plainImageYieldsNoCredentials() throws {
        let url = try Self.testResource("plain-photo", "png")
        #expect(ContentCredentialsReader.manifestJSON(at: url) == nil)
    }
}
