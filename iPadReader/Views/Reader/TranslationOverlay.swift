import SwiftUI

struct TranslationOverlay: View {
    let selectedWord: String
    let contextSentence: String
    let translationResult: TranslationResult?
    let isLoading: Bool
    let error: String?
    let onSave: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack {
            Spacer()

            VStack(alignment: .leading, spacing: 16) {
                // Header
                HStack {
                    Text("Translation")
                        .font(.headline)
                    Spacer()
                    Button(action: onDismiss) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    }
                }

                Divider()

                if isLoading {
                    HStack {
                        Spacer()
                        ProgressView("Translating...")
                        Spacer()
                    }
                    .padding(.vertical, 20)
                } else if let error = error {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                        .font(.subheadline)
                } else if let result = translationResult {
                    // Word translation
                    VStack(alignment: .leading, spacing: 4) {
                        Text(selectedWord)
                            .font(.title2)
                            .fontWeight(.bold)
                        Text(result.wordTranslation)
                            .font(.title3)
                            .foregroundStyle(Color.accentColor)
                    }

                    Divider()

                    // Sentence context
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Context")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                        Text(contextSentence)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(result.sentenceTranslation)
                            .font(.subheadline)
                            .foregroundStyle(Color.accentColor)
                    }

                    // Detected language
                    Text("Detected: \(result.detectedLanguage)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)

                    // Save button
                    Button(action: onSave) {
                        Label("Save Word", systemImage: "bookmark.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }
            }
            .padding(20)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .shadow(radius: 10)
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .animation(.spring(duration: 0.3), value: isLoading)
        .onTapGesture { /* prevent tap-through */ }
    }
}
