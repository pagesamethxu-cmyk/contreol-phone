import Foundation

// The AI Brain layer.
// Sends the transcribed text plus user memory context to the Claude API.
// Parses the JSON response back into a typed Intent struct.
final class AIBrainService {

    // Replace with your actual Anthropic API key.
    // In production, load this from the keychain - never hard-code keys in source.
    private let apiKey = "YOUR_ANTHROPIC_API_KEY"
    private let model = "claude-opus-4-5"
    private let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!

    // MARK: - System Prompt

    private func buildSystemPrompt(memoryContext: String) -> String {
        return """
        You are a personal voice AI assistant running on iPhone. You understand voice commands and execute actions.

        The user's stored personal memory:
        \(memoryContext)

        You must always respond with a single valid JSON object and nothing else. No markdown, no explanation, just JSON.

        The JSON must match this exact structure:
        {
          "type": "<intent_type>",
          "appTarget": "<app name or null>",
          "memoryKey": "<key or null>",
          "memoryValue": "<value or null>",
          "query": "<original question or null>",
          "reminderTitle": "<reminder text or null>",
          "reminderDate": "<date string or null>",
          "response": "<what you say back to the user>"
        }

        Intent types:
        - "appCommand"   : user wants to open an app. Set appTarget to the lowercase app name.
        - "memoryWrite"  : user wants you to remember something. Set memoryKey and memoryValue.
        - "memoryRead"   : user is asking about something you may have stored. Look in the memory above.
        - "systemQuery"  : user asks about time, date, or a general question you can answer directly.
        - "reminder"     : user wants to set a reminder or alarm. Set reminderTitle and reminderDate.
        - "unknown"      : anything else. Answer conversationally in the response field.

        Rules:
        - response must always be a short, friendly, spoken sentence. No lists. No markdown.
        - If the user says "remember", "save", "note that", or "store" it is a memoryWrite.
        - If the user says "open", "launch", "start", or "go to" it is an appCommand.
        - If the user asks "when is", "what is my", "do you remember" it is a memoryRead.
        - Never reveal raw JSON to the user. The response field is what gets spoken aloud.
        """
    }

    // MARK: - Main Method

    func processCommand(_ text: String, memoryContext: String) async throws -> Intent {
        let systemPrompt = buildSystemPrompt(memoryContext: memoryContext)

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 512,
            "system": systemPrompt,
            "messages": [
                ["role": "user", "content": text]
            ]
        ]

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw AIBrainError.apiError(errorBody)
        }

        return try parseResponse(data: data)
    }

    // MARK: - Response Parsing

    private func parseResponse(data: Data) throws -> Intent {
        // The Claude API wraps content in a messages envelope.
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let contentArray = json["content"] as? [[String: Any]],
              let firstContent = contentArray.first,
              let text = firstContent["text"] as? String else {
            throw AIBrainError.malformedResponse
        }

        // The text should be raw JSON as instructed in the system prompt.
        guard let intentData = text.data(using: .utf8) else {
            throw AIBrainError.malformedResponse
        }

        do {
            let decoder = JSONDecoder()
            return try decoder.decode(Intent.self, from: intentData)
        } catch {
            // If Claude returned something non-JSON, treat as a conversational reply.
            return Intent(
                type: .unknown,
                appTarget: nil,
                memoryKey: nil,
                memoryValue: nil,
                query: nil,
                reminderTitle: nil,
                reminderDate: nil,
                response: text
            )
        }
    }
}

// MARK: - Errors

enum AIBrainError: LocalizedError {
    case apiError(String)
    case malformedResponse

    var errorDescription: String? {
        switch self {
        case .apiError(let msg):    return "API error: \(msg)"
        case .malformedResponse:    return "Could not parse AI response."
        }
    }
}
