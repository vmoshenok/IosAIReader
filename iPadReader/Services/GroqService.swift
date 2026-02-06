import Foundation

struct GroqMessage: Codable {
    let role: String
    let content: String
}

struct GroqRequest: Codable {
    let model: String
    let messages: [GroqMessage]
    let temperature: Double
    let max_tokens: Int
    let response_format: ResponseFormat?

    struct ResponseFormat: Codable {
        let type: String
    }
}

struct GroqResponse: Codable {
    let choices: [Choice]

    struct Choice: Codable {
        let message: GroqMessage
    }
}

enum GroqError: LocalizedError {
    case noAPIKey
    case invalidURL
    case networkError(Error)
    case invalidResponse
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "Please set your Groq API key in Settings."
        case .invalidURL:
            return "Invalid API URL."
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .invalidResponse:
            return "Invalid response from API."
        case .apiError(let message):
            return "API error: \(message)"
        }
    }
}

actor GroqService {
    private let baseURL = "https://api.groq.com/openai/v1/chat/completions"

    func sendRequest(
        messages: [GroqMessage],
        model: String,
        apiKey: String,
        jsonMode: Bool = false,
        temperature: Double = 0.3,
        maxTokens: Int = 1024
    ) async throws -> String {
        guard !apiKey.isEmpty else {
            throw GroqError.noAPIKey
        }

        guard let url = URL(string: baseURL) else {
            throw GroqError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body = GroqRequest(
            model: model,
            messages: messages,
            temperature: temperature,
            max_tokens: maxTokens,
            response_format: jsonMode ? GroqRequest.ResponseFormat(type: "json_object") : nil
        )

        request.httpBody = try JSONEncoder().encode(body)

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw GroqError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GroqError.invalidResponse
        }

        if httpResponse.statusCode != 200 {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw GroqError.apiError("HTTP \(httpResponse.statusCode): \(errorBody)")
        }

        let groqResponse = try JSONDecoder().decode(GroqResponse.self, from: data)

        guard let content = groqResponse.choices.first?.message.content else {
            throw GroqError.invalidResponse
        }

        return content
    }
}
