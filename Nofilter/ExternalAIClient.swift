import Foundation
import UIKit

/// Layer 3 — the opt-in external second opinion. Requests go directly from
/// the phone to OpenAI with the user's own key; there is no server of ours
/// in between. Called only after the per-scan consent sheet.
enum ExternalAIClient {
    struct ProvenanceFinding {
        var c2paDetected: Bool
        var c2paModel: String?
        var synthIDDetection: Bool?
    }

    enum ExternalError: LocalizedError {
        case badKey
        case noAccess
        case rateLimited
        case serverError(Int)
        case network(String)

        var errorDescription: String? {
            switch self {
            case .badKey: return "externalError.badKey"
            case .noAccess: return "externalError.noAccess"
            case .rateLimited: return "externalError.rateLimited"
            case .serverError: return "externalError.server"
            case .network: return "externalError.network"
            }
        }
    }

    private static let baseURL = URL(string: "https://api.openai.com/v1")!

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
    static func provenanceCheck(
        imageData: Data,
        apiKey: String,
        session: URLSession = .shared
    ) async throws -> ProvenanceFinding {
        let boundary = "NOFILTER-\(UUID().uuidString)"
        var request = URLRequest(url: baseURL.appendingPathComponent("content_provenance_checks"))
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
    /// instruction. Presented as one more signal, never an oracle.
    static func visionAnalysis(
        imageData: Data,
        apiKey: String,
        replyLanguageName: String,
        session: URLSession = .shared
    ) async throws -> String {
        var request = URLRequest(url: baseURL.appendingPathComponent("chat/completions"))
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let dataURL = "data:image/jpeg;base64,\(imageData.base64EncodedString())"
        let instruction = """
        You are helping a photo-verification app give users one honest signal about a photo. \
        Look at the photo and reply in \(replyLanguageName) with: (1) one short sentence saying \
        whether you see signs it was AI-generated and what they are, (2) a final line exactly in \
        the form "Confidence: low", "Confidence: medium" or "Confidence: high". \
        Never claim certainty or proof either way.
        """
        let payload: [String: Any] = [
            "model": "gpt-4o-mini",
            "max_tokens": 200,
            "messages": [
                [
                    "role": "user",
                    "content": [
                        ["type": "text", "text": instruction],
                        ["type": "image_url", "image_url": ["url": dataURL]],
                    ],
                ]
            ],
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await send(request, session: session)
        struct Envelope: Decodable {
            struct Choice: Decodable {
                struct Message: Decodable { let content: String? }
                let message: Message
            }
            let choices: [Choice]
        }
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: data),
              let content = envelope.choices.first?.message.content, !content.isEmpty
        else {
            throw ExternalError.serverError((response as? HTTPURLResponse)?.statusCode ?? 0)
        }
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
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
        default:
            throw ExternalError.serverError(status)
        }
    }
}
