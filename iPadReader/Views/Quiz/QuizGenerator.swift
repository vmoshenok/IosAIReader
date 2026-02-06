import Foundation
import SwiftData

actor QuizGenerator {
    private let translationService = TranslationService()

    func generateQuiz(
        from words: [SavedWord],
        targetLanguage: String,
        model: String,
        apiKey: String,
        maxWords: Int = 20
    ) async throws -> [QuizQuestion] {
        // Sort by lookup count (most looked up = most important to learn)
        let sortedWords = words
            .filter { !$0.isLearned }
            .sorted { $0.lookupCount > $1.lookupCount }

        let selectedWords = Array(sortedWords.prefix(maxWords))

        guard !selectedWords.isEmpty else {
            return []
        }

        let wordTuples = selectedWords.map {
            (word: $0.word, translation: $0.translation, sentence: $0.originalSentence)
        }

        return try await translationService.generateQuiz(
            words: wordTuples,
            targetLanguage: targetLanguage,
            model: model,
            apiKey: apiKey
        )
    }
}
