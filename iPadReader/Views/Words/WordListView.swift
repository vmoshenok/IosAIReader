import SwiftUI
import SwiftData

struct WordListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedWord.lookupCount, order: .reverse) private var words: [SavedWord]
    @State private var searchText = ""
    @State private var showLearnedWords = false
    @State private var showExportSheet = false

    private var filteredWords: [SavedWord] {
        var result = words
        if !showLearnedWords {
            result = result.filter { !$0.isLearned }
        }
        if !searchText.isEmpty {
            result = result.filter {
                $0.word.localizedCaseInsensitiveContains(searchText) ||
                $0.translation.localizedCaseInsensitiveContains(searchText)
            }
        }
        return result
    }

    var body: some View {
        Group {
            if words.isEmpty {
                emptyState
            } else {
                wordList
            }
        }
        .navigationTitle("Saved Words")
        .searchable(text: $searchText, prompt: "Search words...")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Toggle("Show Learned", isOn: $showLearnedWords)
                    Button(action: { showExportSheet = true }) {
                        Label("Export CSV", systemImage: "square.and.arrow.up")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showExportSheet) {
            if let csvURL = exportToCSV() {
                ShareSheet(activityItems: [csvURL])
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "character.book.closed")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)
            Text("No Words Saved")
                .font(.title2)
                .fontWeight(.semibold)
            Text("Select words while reading a PDF to save them here")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    private var wordList: some View {
        List {
            Section {
                Text("\(filteredWords.count) words")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach(filteredWords) { word in
                WordRow(word: word)
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            modelContext.delete(word)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    .swipeActions(edge: .leading) {
                        Button {
                            word.isLearned.toggle()
                            try? modelContext.save()
                        } label: {
                            Label(
                                word.isLearned ? "Unlearn" : "Learned",
                                systemImage: word.isLearned ? "arrow.uturn.backward" : "checkmark"
                            )
                        }
                        .tint(word.isLearned ? .orange : .green)
                    }
            }
        }
    }

    private func exportToCSV() -> URL? {
        var csv = "Word,Translation,Sentence,Sentence Translation,Lookups,Source Language,Created\n"
        for word in words {
            let row = [
                word.word,
                word.translation,
                word.originalSentence,
                word.sentenceTranslation,
                "\(word.lookupCount)",
                word.sourceLanguage,
                word.createdAt.formatted(date: .abbreviated, time: .omitted)
            ].map { "\"\($0.replacingOccurrences(of: "\"", with: "\"\""))\"" }
            csv += row.joined(separator: ",") + "\n"
        }

        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("saved_words.csv")
        try? csv.write(to: tempURL, atomically: true, encoding: .utf8)
        return tempURL
    }
}

struct WordRow: View {
    let word: SavedWord

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(word.word)
                    .font(.headline)
                if word.isLearned {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                        .font(.caption)
                }
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "eye")
                        .font(.caption2)
                    Text("\(word.lookupCount)")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
            }

            Text(word.translation)
                .font(.subheadline)
                .foregroundStyle(Color.accentColor)

            Text(word.originalSentence)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            Text(word.lastLookedUp.formatted(date: .abbreviated, time: .omitted))
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
