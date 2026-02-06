import Foundation

struct TranslationResult: Codable {
    let wordTranslation: String
    let sentenceTranslation: String
    let detectedLanguage: String
}

struct QuizQuestion: Identifiable {
    let id: UUID
    let question: String
    let correctAnswer: String
    let options: [String]
    let type: String
}

extension QuizQuestion: Codable {
    enum CodingKeys: String, CodingKey {
        case question, correctAnswer, options, type
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = UUID()
        self.question = try container.decode(String.self, forKey: .question)
        self.correctAnswer = try container.decode(String.self, forKey: .correctAnswer)
        self.options = try container.decode([String].self, forKey: .options)
        self.type = try container.decode(String.self, forKey: .type)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(question, forKey: .question)
        try container.encode(correctAnswer, forKey: .correctAnswer)
        try container.encode(options, forKey: .options)
        try container.encode(type, forKey: .type)
    }
}

struct QuizResponse: Codable {
    let questions: [QuizQuestion]
}

actor TranslationService {
    func translateWord(
        word: String,
        sentence: String,
        targetLanguage: String,
        model: String,
        apiKey: String
    ) async throws -> TranslationResult {
        let prompt = """
        Translate the following word and its surrounding sentence into \(targetLanguage).

        Word: "\(word)"
        Sentence: "\(sentence)"

        Respond in JSON format:
        {
            "wordTranslation": "translation of the word",
            "sentenceTranslation": "translation of the full sentence",
            "detectedLanguage": "detected source language name"
        }

        Provide natural, contextual translations. The word translation should reflect its meaning in this specific sentence context.
        """

        let messages = [
            GroqMessage(role: "system", content: "You are a precise translator. Always respond with valid JSON only."),
            GroqMessage(role: "user", content: prompt)
        ]

        let groq = GroqService()
        let response = try await groq.sendRequest(
            messages: messages,
            model: model,
            apiKey: apiKey,
            jsonMode: true
        )

        guard let data = response.data(using: .utf8) else {
            throw GroqError.invalidResponse
        }

        return try JSONDecoder().decode(TranslationResult.self, from: data)
    }

    func generateQuiz(
        words: [(word: String, translation: String, sentence: String)],
        targetLanguage: String,
        model: String,
        apiKey: String
    ) async throws -> [QuizQuestion] {
        let wordList = words.map { "- \($0.word) = \($0.translation) (context: \"\($0.sentence)\")" }
            .joined(separator: "\n")

        let prompt = """
        Generate a vocabulary quiz based on these words (source language to \(targetLanguage)):

        \(wordList)

        Create exactly \(min(words.count, 10)) questions mixing these types:
        1. "word_to_translation": Show the word, pick correct translation from 4 options
        2. "translation_to_word": Show the translation, pick correct original word from 4 options
        3. "fill_in_blank": Show sentence with word replaced by ___, pick correct word from 4 options

        Respond in JSON format:
        {
            "questions": [
                {
                    "question": "the question text",
                    "correctAnswer": "the correct answer",
                    "options": ["option1", "option2", "option3", "option4"],
                    "type": "word_to_translation"
                }
            ]
        }

        Make wrong options plausible but clearly wrong. Shuffle option order.
        """

        let messages = [
            GroqMessage(role: "system", content: "You are a language quiz generator. Always respond with valid JSON only."),
            GroqMessage(role: "user", content: prompt)
        ]

        let groq = GroqService()
        let response = try await groq.sendRequest(
            messages: messages,
            model: model,
            apiKey: apiKey,
            jsonMode: true,
            maxTokens: 2048
        )

        guard let data = response.data(using: .utf8) else {
            throw GroqError.invalidResponse
        }

        let quizResponse = try JSONDecoder().decode(QuizResponse.self, from: data)
        return quizResponse.questions
    }
}
