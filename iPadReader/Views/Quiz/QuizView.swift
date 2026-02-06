import SwiftUI
import SwiftData

struct QuizView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedWord.lookupCount, order: .reverse) private var words: [SavedWord]
    @Query private var settings: [AppSettings]

    @State private var questions: [QuizQuestion] = []
    @State private var currentIndex = 0
    @State private var selectedAnswer: String?
    @State private var isCorrect: Bool?
    @State private var score = 0
    @State private var isLoading = false
    @State private var error: String?
    @State private var quizFinished = false

    private var appSettings: AppSettings? { settings.first }
    private var unlearnedWords: [SavedWord] { words.filter { !$0.isLearned } }

    var body: some View {
        Group {
            if isLoading {
                loadingView
            } else if let error = error {
                errorView(error)
            } else if questions.isEmpty {
                startView
            } else if quizFinished {
                resultsView
            } else {
                questionView
            }
        }
        .navigationTitle("Quiz")
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            Text("Generating quiz...")
                .foregroundStyle(.secondary)
        }
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
            Text("Quiz Generation Failed")
                .font(.title2)
                .fontWeight(.semibold)
            Text(message)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Try Again") { startQuiz() }
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }

    private var startView: some View {
        VStack(spacing: 20) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: 64))
                .foregroundStyle(Color.accentColor)

            Text("Vocabulary Quiz")
                .font(.title)
                .fontWeight(.bold)

            if unlearnedWords.isEmpty {
                Text("Save some words while reading to start quizzing!")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else {
                Text("\(unlearnedWords.count) words available for quiz")
                    .foregroundStyle(.secondary)

                Button(action: startQuiz) {
                    Label("Start Quiz", systemImage: "play.fill")
                        .frame(minWidth: 200)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(appSettings?.groqAPIKey.isEmpty ?? true)

                if appSettings?.groqAPIKey.isEmpty ?? true {
                    Text("Set your Groq API key in Settings first")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
        .padding()
    }

    private var questionView: some View {
        let question = questions[currentIndex]
        return VStack(spacing: 24) {
            // Progress
            HStack {
                Text("Question \(currentIndex + 1) of \(questions.count)")
                    .font(.headline)
                Spacer()
                Text("Score: \(score)")
                    .font(.headline)
                    .foregroundStyle(Color.accentColor)
            }
            .padding(.horizontal)

            ProgressView(value: Double(currentIndex), total: Double(questions.count))
                .padding(.horizontal)

            Spacer()

            // Question type badge
            Text(questionTypeLabel(question.type))
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(.fill.tertiary, in: Capsule())

            // Question
            Text(question.question)
                .font(.title2)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()

            // Options
            VStack(spacing: 12) {
                ForEach(question.options, id: \.self) { option in
                    Button(action: { selectAnswer(option, correct: question.correctAnswer) }) {
                        HStack {
                            Text(option)
                                .font(.body)
                            Spacer()
                            if selectedAnswer != nil {
                                if option == question.correctAnswer {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                } else if option == selectedAnswer && option != question.correctAnswer {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.red)
                                }
                            }
                        }
                        .padding()
                        .background(optionBackground(option, correct: question.correctAnswer))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(selectedAnswer != nil)
                    .tint(.primary)
                }
            }
            .padding(.horizontal)

            Spacer()

            // Next button (visible after answering)
            if selectedAnswer != nil {
                Button(action: nextQuestion) {
                    Text(currentIndex < questions.count - 1 ? "Next Question" : "See Results")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
    }

    private var resultsView: some View {
        VStack(spacing: 24) {
            Image(systemName: score > questions.count / 2 ? "star.fill" : "arrow.trianglehead.counterclockwise")
                .font(.system(size: 64))
                .foregroundStyle(score > questions.count / 2 ? .yellow : .orange)

            Text("Quiz Complete!")
                .font(.title)
                .fontWeight(.bold)

            Text("\(score) / \(questions.count)")
                .font(.system(size: 48, weight: .bold))
                .foregroundStyle(Color.accentColor)

            Text(resultMessage)
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 16) {
                Button(action: startQuiz) {
                    Label("New Quiz", systemImage: "arrow.trianglehead.counterclockwise")
                }
                .buttonStyle(.borderedProminent)

                Button(action: resetQuiz) {
                    Label("Back", systemImage: "house")
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
    }

    private var resultMessage: String {
        let percentage = Double(score) / Double(questions.count)
        switch percentage {
        case 0.9...1.0: return "Excellent! You really know these words!"
        case 0.7..<0.9: return "Great job! Keep practicing!"
        case 0.5..<0.7: return "Good effort! Review the tricky ones."
        default: return "Keep studying! You'll get there."
        }
    }

    private func questionTypeLabel(_ type: String) -> String {
        switch type {
        case "word_to_translation": return "Translate the Word"
        case "translation_to_word": return "Find the Original"
        case "fill_in_blank": return "Fill in the Blank"
        default: return "Question"
        }
    }

    private func optionBackground(_ option: String, correct: String) -> some ShapeStyle {
        guard let selected = selectedAnswer else {
            return AnyShapeStyle(.fill.tertiary)
        }
        if option == correct {
            return AnyShapeStyle(.green.opacity(0.2))
        }
        if option == selected {
            return AnyShapeStyle(.red.opacity(0.2))
        }
        return AnyShapeStyle(.fill.tertiary)
    }

    private func selectAnswer(_ answer: String, correct: String) {
        selectedAnswer = answer
        isCorrect = answer == correct
        if answer == correct {
            score += 1
        }
    }

    private func nextQuestion() {
        if currentIndex < questions.count - 1 {
            currentIndex += 1
            selectedAnswer = nil
            isCorrect = nil
        } else {
            quizFinished = true
        }
    }

    private func startQuiz() {
        guard let settings = appSettings else { return }

        questions = []
        currentIndex = 0
        selectedAnswer = nil
        isCorrect = nil
        score = 0
        quizFinished = false
        error = nil
        isLoading = true

        Task {
            let generator = QuizGenerator()
            do {
                let generated = try await generator.generateQuiz(
                    from: unlearnedWords,
                    targetLanguage: settings.targetLanguage,
                    model: settings.selectedModel,
                    apiKey: settings.groqAPIKey
                )
                questions = generated
                if generated.isEmpty {
                    error = "No questions could be generated. Save more words first."
                }
            } catch {
                self.error = error.localizedDescription
            }
            isLoading = false
        }
    }

    private func resetQuiz() {
        questions = []
        currentIndex = 0
        selectedAnswer = nil
        isCorrect = nil
        score = 0
        quizFinished = false
        error = nil
    }
}
