import Foundation
import UIKit

/// Layer 3 — the opt-in external second opinion. Requests go directly from
/// the phone to the chosen provider with the user's own key; there is no
/// server of ours in between. Called only after the per-scan consent sheet,
/// which always names the provider that will receive the photo.
enum ExternalAIClient {
    struct ProvenanceFinding {
        var c2paDetected: Bool
        var c2paModel: String?
        var synthIDDetection: Bool?
    }

    enum ExternalError: LocalizedError {
        case badKey
        case noAccess
        case modelNotFound
        case rateLimited
        case serverError(Int)
        case network(String)

        var errorDescription: String? {
            switch self {
            case .badKey: return "externalError.badKey"
            case .noAccess: return "externalError.noAccess"
            case .modelNotFound: return "externalError.modelNotFound"
            case .rateLimited: return "externalError.rateLimited"
            case .serverError: return "externalError.server"
            case .network: return "externalError.network"
            }
        }
    }

    private static let openAIBaseURL = URL(string: "https://api.openai.com/v1")!
    private static let anthropicBaseURL = URL(string: "https://api.anthropic.com/v1")!
    private static let googleBaseURL = URL(string: "https://generativelanguage.googleapis.com/v1beta")!

    /// §15 privacy rule: what leaves the phone carries no location or
    /// editing metadata. Re-encoding into a fresh JPEG drops every EXIF/GPS
    /// tag of the source file. Returns nil when the data is not decodable,
    /// so callers can fail closed instead of sending original bytes.
    static func metadataStrippedJPEG(from imageData: Data) -> Data? {
        guard let image = UIImage(data: imageData) else { return nil }
        return image.jpegData(compressionQuality: 0.9)
    }

    /// Official verification of OpenAI-issued provenance signals
    /// (Content Credentials + SynthID watermark) for the uploaded image.
    /// OpenAI is the only provider that offers this.
    static func provenanceCheck(
        imageData: Data,
        apiKey: String,
        session: URLSession = .shared
    ) async throws -> ProvenanceFinding {
        let boundary = "NOFILTER-\(UUID().uuidString)"
        var request = URLRequest(url: openAIBaseURL.appendingPathComponent("content_provenance_checks"))
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"photo.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body

        let (data, response) = try await send(request, session: session)
        struct Envelope: Decodable {
            struct Entry: Decodable {
                let type: String
                let outcome: String
                let model: String?
            }
            let results: [Entry]
        }
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: data) else {
            throw ExternalError.serverError((response as? HTTPURLResponse)?.statusCode ?? 0)
        }

        var finding = ProvenanceFinding(c2paDetected: false, c2paModel: nil, synthIDDetection: nil)
        for entry in envelope.results {
            if entry.type == "c2pa" {
                finding.c2paDetected = entry.outcome == "detected"
                finding.c2paModel = entry.model
            } else if entry.type == "synthid" {
                finding.synthIDDetection = entry.outcome == "detected"
            }
        }
        return finding
    }

    /// A vision-model read of the photo, prompted with our detection
    /// instruction. Presented as one more signal, never an oracle. Every
    /// provider gets the same instruction and the same metadata-stripped
    /// JPEG.
    static func visionAnalysis(
        provider: AIProvider,
        imageData: Data,
        apiKey: String,
        replyLanguageName: String,
        session: URLSession = .shared
    ) async throws -> String {
        guard let model = ProviderPreferences.model(for: provider) else {
            throw ExternalError.modelNotFound
        }
        do {
            switch provider {
            case .anthropic:
                return try await anthropicVision(
                    model: model, imageData: imageData, apiKey: apiKey,
                    replyLanguageName: replyLanguageName, session: session)
            case .google:
                return try await googleVision(
                    model: model, imageData: imageData, apiKey: apiKey,
                    replyLanguageName: replyLanguageName, session: session)
            case .openai, .xai, .mistral, .openrouter, .custom:
                guard let baseURL = chatCompletionsBaseURL(for: provider) else {
                    throw ExternalError.modelNotFound
                }
                let request = try chatCompletionsRequest(
                    baseURL: baseURL,
                    model: model,
                    // Current OpenAI models reject the older `max_tokens`;
                    // compatible services still expect it.
                    tokenLimitField: provider == .openai ? "max_completion_tokens" : "max_tokens",
                    imageData: imageData,
                    apiKey: apiKey,
                    replyLanguageName: replyLanguageName)
                return try await chatCompletionsVision(request, session: session)
            }
        } catch ExternalError.noAccess {
            // A 404 here means the model name (or custom address) is wrong.
            throw ExternalError.modelNotFound
        }
    }

    static func chatCompletionsBaseURL(for provider: AIProvider) -> URL? {
        switch provider {
        case .openai: openAIBaseURL
        case .xai: URL(string: "https://api.x.ai/v1")
        case .mistral: URL(string: "https://api.mistral.ai/v1")
        case .openrouter: URL(string: "https://openrouter.ai/api/v1")
        case .custom: ProviderPreferences.customBaseURL()
        case .anthropic, .google: nil
        }
    }

    private static func detectionInstruction(replyLanguageName: String) -> String {
        """
        You are helping a photo-verification app give users one honest signal about a photo. \
        Look at the photo and reply in \(replyLanguageName) with: (1) one short sentence saying \
        whether you see signs it was AI-generated and what they are, (2) a final line exactly in \
        the form "Confidence: low", "Confidence: medium" or "Confidence: high". \
        Never claim certainty or proof either way.
        """
    }

    /// The chat-completions format OpenAI defined and most other services
    /// accept (Grok, Mistral, OpenRouter, custom addresses).
    static func chatCompletionsRequest(
        baseURL: URL,
        model: String,
        tokenLimitField: String,
        imageData: Data,
        apiKey: String,
        replyLanguageName: String
    ) throws -> URLRequest {
        var request = URLRequest(url: baseURL.appendingPathComponent("chat/completions"))
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let dataURL = "data:image/jpeg;base64,\(imageData.base64EncodedString())"
        let payload: [String: Any] = [
            "model": model,
            // Reasoning models spend part of this before they answer.
            tokenLimitField: 2048,
            "messages": [
                [
                    "role": "user",
                    "content": [
                        ["type": "text", "text": detectionInstruction(replyLanguageName: replyLanguageName)],
                        ["type": "image_url", "image_url": ["url": dataURL]],
                    ],
                ]
            ],
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        return request
    }

    private static func chatCompletionsVision(
        _ request: URLRequest,
        session: URLSession
    ) async throws -> String {
        let (data, _) = try await send(request, session: session)
        struct Envelope: Decodable {
            struct Choice: Decodable {
                struct Message: Decodable { let content: String? }
                let message: Message
            }
            let choices: [Choice]
        }
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: data),
              let content = envelope.choices.first?.message.content?
                  .trimmingCharacters(in: .whitespacesAndNewlines),
              !content.isEmpty
        else {
            throw ExternalError.serverError(0)
        }
        return content
    }

    private static func anthropicVision(
        model: String,
        imageData: Data,
        apiKey: String,
        replyLanguageName: String,
        session: URLSession
    ) async throws -> String {
        var request = URLRequest(url: anthropicBaseURL.appendingPathComponent("messages"))
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: Any] = [
            "model": model,
            "max_tokens": 1024,
            "messages": [
                [
                    "role": "user",
                    "content": [
                        ["type": "image", "source": [
                            "type": "base64",
                            "media_type": "image/jpeg",
                            "data": imageData.base64EncodedString(),
                        ]],
                        ["type": "text", "text": detectionInstruction(replyLanguageName: replyLanguageName)],
                    ],
                ]
            ],
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, _) = try await send(request, session: session)
        struct Envelope: Decodable {
            struct Block: Decodable { let type: String?; let text: String? }
            let content: [Block]?
        }
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: data) else {
            throw ExternalError.serverError(0)
        }
        let text = envelope.content?
            .filter { $0.type == "text" || $0.text != nil }
            .compactMap { $0.text }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let text, !text.isEmpty else {
            throw ExternalError.serverError(0)
        }
        return text
    }

    private static func googleVision(
        model: String,
        imageData: Data,
        apiKey: String,
        replyLanguageName: String,
        session: URLSession
    ) async throws -> String {
        var request = URLRequest(url: googleBaseURL
            .appendingPathComponent("models/\(model):generateContent"))
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: Any] = [
            "contents": [[
                "parts": [
                    ["text": detectionInstruction(replyLanguageName: replyLanguageName)],
                    ["inline_data": ["mime_type": "image/jpeg", "data": imageData.base64EncodedString()]],
                ]
            ]]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, _) = try await send(request, session: session)
        struct Envelope: Decodable {
            struct Part: Decodable { let text: String? }
            struct Content: Decodable { let parts: [Part]? }
            struct Candidate: Decodable { let content: Content? }
            let candidates: [Candidate]?
        }
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: data) else {
            throw ExternalError.serverError(0)
        }
        let text = envelope.candidates?.first?.content?.parts?
            .compactMap { $0.text }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let text, !text.isEmpty else {
            throw ExternalError.serverError(0)
        }
        return text
    }

    private static func send(
        _ request: URLRequest,
        session: URLSession
    ) async throws -> (Data, URLResponse) {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            throw ExternalError.network(error.localizedDescription)
        } catch {
            throw ExternalError.network(error.localizedDescription)
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200...299:
            return (data, response)
        case 401:
            throw ExternalError.badKey
        case 404:
            throw ExternalError.noAccess
        case 429:
            throw ExternalError.rateLimited
        case 403:
            // Google reports an invalid or restricted key as 403.
            throw ExternalError.badKey
        case 400:
            // Google reports an invalid API key as 400 with a message.
            if let text = String(data: data, encoding: .utf8),
               text.lowercased().contains("api key") {
                throw ExternalError.badKey
            }
            throw ExternalError.serverError(status)
        default:
            throw ExternalError.serverError(status)
        }
    }
}
