import XCTest

@testable import Nofilter

/// 1.0 multi-provider contract: one key per provider, only OpenAI carries
/// official provenance, old records migrate, and no provider's opinion ever
/// downgrades the citable origin.
final class ProviderContractTests: XCTestCase {

    func testKeychainAccountsAreDistinctAndOpenAIKeepsLegacyName() {
        let accounts = AIProvider.allCases.map { $0.keychainAccount }
        XCTAssertEqual(Set(accounts).count, accounts.count, "accounts must not collide")
        XCTAssertEqual(AIProvider.openai.keychainAccount, "openai-api-key")
    }

    func testOnlyOpenAISupportsOfficialProvenance() {
        for provider in AIProvider.allCases {
            XCTAssertEqual(provider.supportsOfficialProvenance, provider == .openai)
        }
    }

    func testCustomAddressIsNormalizedAndHTTPSOnly() {
        let expected = "https://api.example.com/v1"
        for input in ["https://api.example.com/v1", " api.example.com/v1/ ",
                      "https://api.example.com/v1/chat/completions"] {
            XCTAssertEqual(ProviderPreferences.normalizedBaseURL(input)?.absoluteString, expected)
        }
        for input in ["", "http://api.example.com/v1", "ftp://example.com",
                      "https://user:pass@example.com/v1"] {
            XCTAssertNil(ProviderPreferences.normalizedBaseURL(input), "should reject \(input)")
        }
    }

    func testModelOverrideFallsBackToDefaultWhenCleared() throws {
        let suite = "ProviderContractTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        XCTAssertEqual(ProviderPreferences.model(for: .xai, in: defaults), AIProvider.xai.defaultVisionModel)
        ProviderPreferences.setModel(" other-model ", for: .xai, in: defaults)
        XCTAssertEqual(ProviderPreferences.model(for: .xai, in: defaults), "other-model")
        ProviderPreferences.setModel("  ", for: .xai, in: defaults)
        XCTAssertEqual(ProviderPreferences.model(for: .xai, in: defaults), AIProvider.xai.defaultVisionModel)
        XCTAssertNil(ProviderPreferences.model(for: .custom, in: defaults))
    }

    func testChatCompletionsRequestShape() throws {
        let request = try ExternalAIClient.chatCompletionsRequest(
            baseURL: URL(string: "https://api.example.com/v1")!,
            model: "vision-1", tokenLimitField: "max_tokens",
            imageData: Data([1, 2, 3]), apiKey: "k", replyLanguageName: "English")
        XCTAssertEqual(request.url?.absoluteString, "https://api.example.com/v1/chat/completions")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer k")
        let body = try XCTUnwrap(request.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["model"] as? String, "vision-1")
        XCTAssertNotNil(json["max_tokens"])
    }

    func testLegacyRecordMigratesToPerProviderResults() throws {
        // Build a record the pre-1.0 way (one completed answer in `external`,
        // no `externalResults`), encode it, strip the new key, decode: the
        // answer must move into a per-provider entry attributed to OpenAI.
        let legacy = ScanReport(
            origin: OriginSignal(kind: .noCredentials, toolName: nil, metadataHints: []),
            visual: VisualSignal(score: 0.3, observations: [], failureText: nil),
            external: ExternalSignal(
                status: .completed,
                summary: "Looks natural.",
                confidenceWord: "low",
                officialC2PADetected: false,
                officialC2PAModel: nil,
                officialSynthIDDetection: false
            ),
            externalResults: [],
            verdict: .noAISignals
        )
        let encoded = try JSONEncoder().encode(legacy)
        var object = try JSONSerialization.jsonObject(with: encoded) as! [String: Any]
        object.removeValue(forKey: "externalResults")
        let legacyData = try JSONSerialization.data(withJSONObject: object)

        let decoded = try JSONDecoder().decode(ScanReport.self, from: legacyData)
        XCTAssertNil(decoded.external, "legacy completed answer moves out of the live slot")
        XCTAssertEqual(decoded.externalResults.count, 1)
        XCTAssertEqual(decoded.externalResults.first?.provider, .openai)
        XCTAssertEqual(decoded.externalResults.first?.summary, "Looks natural.")
        XCTAssertEqual(decoded.externalResults.first?.officialSynthIDDetection, false)
        XCTAssertEqual(decoded.verdict, .noAISignals)
    }

    func testVisionOpinionNeverOverridesCitableOrigin() {
        let origin = OriginSignal(kind: .contentCredentials, toolName: "DALL·E 3", metadataHints: [])
        // A completed vision-opinion result (Claude) must not touch the
        // provenance verdict, whatever it says.
        let opinion = ExternalSignal(
            status: .completed,
            provider: .anthropic,
            summary: "Looks AI-generated. Confidence: high",
            confidenceWord: "high"
        )
        let merged = AnalysisEngine.combinedVerdict(
            origin: origin,
            visual: VisualSignal(score: 0.2, observations: [], failureText: nil),
            externals: [opinion]
        )
        guard case .provenanceFound(let tool) = merged.verdict else {
            XCTFail("expected provenanceFound, got \(merged.verdict)")
            return
        }
        XCTAssertEqual(tool, "DALL·E 3")
    }
}
