import Foundation
import SwiftData

@Model
final class AppSettings {
    var id: UUID
    var targetLanguage: String
    var sentenceContext: Int
    var groqAPIKey: String
    var selectedModel: String

    init() {
        self.id = UUID()
        self.targetLanguage = "Russian"
        self.sentenceContext = 2
        self.groqAPIKey = ""
        self.selectedModel = "llama-3.3-70b-versatile"
    }

    static let availableLanguages = [
        "Russian", "English", "Spanish", "French", "German",
        "Italian", "Portuguese", "Chinese", "Japanese", "Korean",
        "Arabic", "Turkish", "Dutch", "Polish", "Ukrainian"
    ]

    static let availableModels = [
        "llama-3.3-70b-versatile",
        "llama-3.1-8b-instant",
        "mixtral-8x7b-32768",
        "gemma2-9b-it"
    ]
}
