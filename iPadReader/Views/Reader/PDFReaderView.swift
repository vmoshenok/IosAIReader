import SwiftUI
import PDFKit
import SwiftData

struct PDFReaderView: View {
    let documentURL: URL
    @Environment(\.modelContext) private var modelContext
    @Query private var settings: [AppSettings]

    @State private var selectedText: String = ""
    @State private var contextSentence: String = ""
    @State private var showTranslation = false
    @State private var translationResult: TranslationResult?
    @State private var isTranslating = false
    @State private var translationError: String?

    private var appSettings: AppSettings? { settings.first }

    var body: some View {
        ZStack {
            PDFKitView(
                url: documentURL,
                onTextSelected: handleTextSelection
            )
            .ignoresSafeArea()

            if showTranslation {
                TranslationOverlay(
                    selectedWord: selectedText,
                    contextSentence: contextSentence,
                    translationResult: translationResult,
                    isLoading: isTranslating,
                    error: translationError,
                    onSave: saveWord,
                    onDismiss: { showTranslation = false }
                )
            }
        }
        .navigationTitle(documentURL.lastPathComponent)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func handleTextSelection(text: String, page: PDFPage) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        selectedText = trimmed

        let sentenceCount = appSettings?.sentenceContext ?? 2
        if let pageText = SentenceExtractor.extractPageText(from: page) {
            contextSentence = SentenceExtractor.extractSentences(
                around: trimmed,
                in: pageText,
                count: sentenceCount
            )
        } else {
            contextSentence = trimmed
        }

        translationResult = nil
        translationError = nil
        showTranslation = true

        Task {
            await translateSelection()
        }
    }

    private func translateSelection() async {
        guard let settings = appSettings, !settings.groqAPIKey.isEmpty else {
            translationError = "Please set your Groq API key in Settings."
            return
        }

        isTranslating = true
        translationError = nil

        let service = TranslationService()
        do {
            let result = try await service.translateWord(
                word: selectedText,
                sentence: contextSentence,
                targetLanguage: settings.targetLanguage,
                model: settings.selectedModel,
                apiKey: settings.groqAPIKey
            )
            translationResult = result
        } catch {
            translationError = error.localizedDescription
        }

        isTranslating = false
    }

    private func saveWord() {
        guard let result = translationResult else { return }

        let descriptor = FetchDescriptor<SavedWord>(
            predicate: #Predicate<SavedWord> { $0.word == selectedText }
        )

        if let existing = try? modelContext.fetch(descriptor).first {
            existing.incrementLookup()
        } else {
            let word = SavedWord(
                word: selectedText,
                originalSentence: contextSentence,
                translation: result.wordTranslation,
                sentenceTranslation: result.sentenceTranslation,
                sourceLanguage: result.detectedLanguage,
                targetLanguage: appSettings?.targetLanguage ?? "Russian"
            )
            modelContext.insert(word)
        }

        try? modelContext.save()
        showTranslation = false
    }
}

struct PDFKitView: UIViewRepresentable {
    let url: URL
    let onTextSelected: (String, PDFPage) -> Void

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.document = PDFDocument(url: url)
        pdfView.delegate = context.coordinator

        NotificationCenter.default.addObserver(
            context.coordinator,
            selector: #selector(Coordinator.handleSelectionChange(_:)),
            name: .PDFViewSelectionChanged,
            object: pdfView
        )

        return pdfView
    }

    func updateUIView(_ uiView: PDFView, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onTextSelected: onTextSelected)
    }

    class Coordinator: NSObject, PDFViewDelegate {
        let onTextSelected: (String, PDFPage) -> Void
        private var selectionTimer: Timer?

        init(onTextSelected: @escaping (String, PDFPage) -> Void) {
            self.onTextSelected = onTextSelected
        }

        @objc func handleSelectionChange(_ notification: Notification) {
            selectionTimer?.invalidate()

            // Debounce: wait for selection to stabilize
            selectionTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self] _ in
                guard let pdfView = notification.object as? PDFView,
                      let selection = pdfView.currentSelection,
                      let text = selection.string,
                      !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                      let page = selection.pages.first else {
                    return
                }

                DispatchQueue.main.async {
                    self?.onTextSelected(text, page)
                }
            }
        }
    }
}
