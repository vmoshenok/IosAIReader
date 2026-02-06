import Foundation
import SwiftData

@Model
final class SavedWord {
    var id: UUID
    var word: String
    var originalSentence: String
    var translation: String
    var sentenceTranslation: String
    var sourceLanguage: String
    var targetLanguage: String
    var lookupCount: Int
    var createdAt: Date
    var lastLookedUp: Date
    var isLearned: Bool

    init(
        word: String,
        originalSentence: String,
        translation: String,
        sentenceTranslation: String,
        sourceLanguage: String,
        targetLanguage: String
    ) {
        self.id = UUID()
        self.word = word
        self.originalSentence = originalSentence
        self.translation = translation
        self.sentenceTranslation = sentenceTranslation
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.lookupCount = 1
        self.createdAt = Date()
        self.lastLookedUp = Date()
        self.isLearned = false
    }

    func incrementLookup() {
        lookupCount += 1
        lastLookedUp = Date()
    }
}
