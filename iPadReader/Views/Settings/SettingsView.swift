import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settings: [AppSettings]
    @Query private var words: [SavedWord]
    @State private var showClearConfirmation = false
    @State private var showAPIKeyInfo = false

    var body: some View {
        Group {
            if let appSettings = settings.first {
                settingsForm(appSettings)
            } else {
                ProgressView("Loading settings...")
                    .onAppear {
                        modelContext.insert(AppSettings())
                        try? modelContext.save()
                    }
            }
        }
        .navigationTitle("Settings")
    }

    private func settingsForm(_ s: AppSettings) -> some View {
        Form {
            // Translation
            Section("Translation") {
                Picker("Target Language", selection: Binding(
                    get: { s.targetLanguage },
                    set: { s.targetLanguage = $0; try? modelContext.save() }
                )) {
                    ForEach(AppSettings.availableLanguages, id: \.self) { lang in
                        Text(lang).tag(lang)
                    }
                }
            }

            // Groq API
            Section {
                SecureField("Groq API Key", text: Binding(
                    get: { s.groqAPIKey },
                    set: { s.groqAPIKey = $0; try? modelContext.save() }
                ))
                .textContentType(.password)
                .autocorrectionDisabled()

                Picker("Model", selection: Binding(
                    get: { s.selectedModel },
                    set: { s.selectedModel = $0; try? modelContext.save() }
                )) {
                    ForEach(AppSettings.availableModels, id: \.self) { model in
                        Text(model).tag(model)
                    }
                }

                Button(action: { showAPIKeyInfo = true }) {
                    Label("How to get an API key", systemImage: "info.circle")
                }
                .alert("Groq API Key", isPresented: $showAPIKeyInfo) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text("1. Go to console.groq.com\n2. Sign up (free, no credit card)\n3. Create an API key\n4. Paste it above\n\nFree tier: 14,400 requests/day")
                }
            } header: {
                Text("Groq API")
            } footer: {
                if s.groqAPIKey.isEmpty {
                    Text("API key required for translation and quiz features.")
                        .foregroundStyle(.red)
                } else {
                    Text("API key is stored locally on this device only.")
                }
            }

            // Reader
            Section {
                Picker("Sentence Context", selection: Binding(
                    get: { s.sentenceContext },
                    set: { s.sentenceContext = $0; try? modelContext.save() }
                )) {
                    Text("1 sentence").tag(1)
                    Text("2 sentences").tag(2)
                    Text("3 sentences").tag(3)
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Reader")
            } footer: {
                Text("Number of sentences to include around the selected word for context.")
            }

            // Data
            Section("Data") {
                HStack {
                    Text("Saved Words")
                    Spacer()
                    Text("\(words.count)")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Text("Learned Words")
                    Spacer()
                    Text("\(words.filter { $0.isLearned }.count)")
                        .foregroundStyle(.secondary)
                }

                Button(role: .destructive, action: { showClearConfirmation = true }) {
                    Label("Clear All Words", systemImage: "trash")
                }
                .confirmationDialog(
                    "Clear All Words?",
                    isPresented: $showClearConfirmation,
                    titleVisibility: .visible
                ) {
                    Button("Clear All", role: .destructive) {
                        for word in words {
                            modelContext.delete(word)
                        }
                        try? modelContext.save()
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("This will permanently delete all \(words.count) saved words. This cannot be undone.")
                }
            }

            // About
            Section("About") {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0")
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Text("Platform")
                    Spacer()
                    Text("iPadOS 18.0+")
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
