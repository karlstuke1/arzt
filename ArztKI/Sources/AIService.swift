import Foundation
import UIKit

enum AIServiceError: LocalizedError {
    case missingAPIKey
    case invalidResponse
    case http(status: Int, body: String)
    case decodingFailed

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "Bitte trage deinen OpenRouter API-Key in die Info.plist ein."
        case .invalidResponse:
            return "Die Antwort konnte nicht gelesen werden."
        case .http(let status, let body):
            return "Serverfehler (\(status)): \(body)"
        case .decodingFailed:
            return "Die Antwort konnte nicht verarbeitet werden."
        }
    }
}

final class AIService {
    static let shared = AIService()

    private let decoder = JSONDecoder()
    private let session: URLSession

    private init(session: URLSession = .shared) {
        self.session = session
    }

    func sendChat(history: [ChatMessage], newText: String, image: UIImage?, profile: UserProfile) async throws -> ChatAIResponse {
        guard !AppConfig.apiKey.isEmpty, AppConfig.apiKey != "PASTE_YOUR_OPENROUTER_KEY_HERE" else {
            throw AIServiceError.missingAPIKey
        }

        let currentText = newText.trimmedOrNil ?? "Bitte hilf mir bei der Einordnung dieses Bildes."

        var messages: [[String: Any]] = [
            ["role": "system", "content": PromptBuilder.chatSystemPrompt(profile: profile)]
        ]
        messages.append(contentsOf: historyMessages(from: history))

        if let imageDataURL = image?.base64DataURL() {
            messages.append([
                "role": "user",
                "content": [
                    ["type": "text", "text": currentText],
                    ["type": "image_url", "image_url": ["url": imageDataURL]]
                ]
            ])
        } else {
            messages.append(["role": "user", "content": currentText])
        }

        let body: [String: Any] = [
            "model": image == nil ? AppConfig.chatModel : AppConfig.visionModel,
            "messages": messages,
            "temperature": 0.25,
            "max_completion_tokens": 1100,
            "stream": false,
            "provider": [
                "require_parameters": true,
                "data_collection": "deny",
                "zdr": true
            ],
            "response_format": PromptBuilder.chatResponseFormat,
            "plugins": [["id": "response-healing"]]
        ]

        let rawContent = try await performRequest(body: body)
        return try decodeStructured(ChatAIResponse.self, from: rawContent)
    }

    func analyzeImage(_ image: UIImage, note: String?, profile: UserProfile) async throws -> ImageAssessmentResponse {
        guard !AppConfig.apiKey.isEmpty, AppConfig.apiKey != "PASTE_YOUR_OPENROUTER_KEY_HERE" else {
            throw AIServiceError.missingAPIKey
        }

        guard let dataURL = image.base64DataURL(maxDimension: 1600, compression: 0.82) else {
            throw AIServiceError.invalidResponse
        }

        let promptText = note?.trimmedOrNil ?? "Bitte analysiere dieses Foto vorsichtig und medizinisch zurückhaltend."

        let body: [String: Any] = [
            "model": AppConfig.visionModel,
            "messages": [
                ["role": "system", "content": PromptBuilder.imageSystemPrompt(profile: profile, note: note)],
                [
                    "role": "user",
                    "content": [
                        ["type": "text", "text": promptText],
                        ["type": "image_url", "image_url": ["url": dataURL]]
                    ]
                ]
            ],
            "temperature": 0.15,
            "max_completion_tokens": 1200,
            "stream": false,
            "provider": [
                "require_parameters": true,
                "data_collection": "deny",
                "zdr": true
            ],
            "response_format": PromptBuilder.imageResponseFormat,
            "plugins": [["id": "response-healing"]]
        ]

        let rawContent = try await performRequest(body: body)
        return try decodeStructured(ImageAssessmentResponse.self, from: rawContent)
    }

    private func historyMessages(from history: [ChatMessage]) -> [[String: Any]] {
        history.suffix(10).map { message in
            switch message.role {
            case .user:
                let text = message.text.trimmedOrNil
                    ?? (message.imageData != nil ? "Der Nutzer hat zuvor ein Foto geteilt." : "")
                return ["role": "user", "content": text]
            case .assistant:
                let text = message.richResponse?.answerText.trimmedOrNil
                    ?? message.text.trimmedOrNil
                    ?? ""
                return ["role": "assistant", "content": text]
            }
        }
    }

    private func performRequest(body: [String: Any]) async throws -> String {
        var request = URLRequest(url: AppConfig.endpoint)
        request.httpMethod = "POST"
        request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(AppConfig.apiKey)", forHTTPHeaderField: "Authorization")
        if !AppConfig.siteURL.isEmpty {
            request.setValue(AppConfig.siteURL, forHTTPHeaderField: "HTTP-Referer")
        }
        if !AppConfig.appName.isEmpty {
            request.setValue(AppConfig.appName, forHTTPHeaderField: "X-Title")
        }

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIServiceError.invalidResponse
        }

        if !(200...299).contains(httpResponse.statusCode) {
            let bodyString = String(data: data, encoding: .utf8) ?? "Unbekannter Fehler"
            throw AIServiceError.http(status: httpResponse.statusCode, body: bodyString)
        }

        let completion = try decoder.decode(OpenRouterCompletionResponse.self, from: data)
        guard let content = completion.choices.first?.message.content.plainText, !content.isEmpty else {
            throw AIServiceError.invalidResponse
        }
        return content
    }

    private func decodeStructured<T: Decodable>(_ type: T.Type, from rawContent: String) throws -> T {
        if let data = rawContent.data(using: .utf8), let object = try? decoder.decode(type, from: data) {
            return object
        }

        if let extracted = JSONExtractor.firstJSONObject(in: rawContent),
           let data = extracted.data(using: .utf8),
           let object = try? decoder.decode(type, from: data) {
            return object
        }

        throw AIServiceError.decodingFailed
    }
}

struct OpenRouterCompletionResponse: Decodable {
    let choices: [Choice]

    struct Choice: Decodable {
        let message: Message
    }

    struct Message: Decodable {
        let content: FlexibleContent
    }
}

enum FlexibleContent: Decodable {
    case text(String)
    case parts([OpenRouterContentPart])

    var plainText: String? {
        switch self {
        case .text(let text):
            return text
        case .parts(let parts):
            let joined = parts.compactMap(\.text).joined(separator: "\n")
            return joined.isEmpty ? nil : joined
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let text = try? container.decode(String.self) {
            self = .text(text)
            return
        }
        if let parts = try? container.decode([OpenRouterContentPart].self) {
            self = .parts(parts)
            return
        }
        throw DecodingError.typeMismatch(
            FlexibleContent.self,
            DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Unsupported content format")
        )
    }
}

struct OpenRouterContentPart: Decodable {
    let type: String?
    let text: String?
}
