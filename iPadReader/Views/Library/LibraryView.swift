import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @State private var showDocumentPicker = false
    @State private var recentDocuments: [URL] = []
    @State private var selectedDocument: URL?
    @State private var navigateToReader = false
    @AppStorage("recentPDFs") private var recentPDFsData: Data = Data()

    var body: some View {
        Group {
            if recentDocuments.isEmpty {
                emptyState
            } else {
                documentList
            }
        }
        .navigationTitle("Library")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { showDocumentPicker = true }) {
                    Label("Open PDF", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showDocumentPicker) {
            DocumentPicker(onPick: handleDocumentPicked)
        }
        .navigationDestination(isPresented: $navigateToReader) {
            if let url = selectedDocument {
                PDFReaderView(documentURL: url)
            }
        }
        .onAppear {
            loadRecentDocuments()
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)
            Text("No PDFs Yet")
                .font(.title2)
                .fontWeight(.semibold)
            Text("Tap the + button to open a PDF document")
                .foregroundStyle(.secondary)
            Button(action: { showDocumentPicker = true }) {
                Label("Open PDF", systemImage: "folder")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
    }

    private var documentList: some View {
        List {
            ForEach(recentDocuments, id: \.absoluteString) { url in
                Button(action: {
                    openDocument(url)
                }) {
                    HStack(spacing: 12) {
                        Image(systemName: "doc.fill")
                            .font(.title2)
                            .foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading) {
                            Text(url.lastPathComponent)
                                .font(.body)
                                .lineLimit(1)
                            Text(url.deletingLastPathComponent().lastPathComponent)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 4)
                }
                .tint(.primary)
            }
            .onDelete(perform: removeDocuments)
        }
    }

    private func handleDocumentPicked(_ url: URL) {
        guard url.startAccessingSecurityScopedResource() else { return }

        // Copy to app's documents directory for persistent access
        let documentsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let destination = documentsDir.appendingPathComponent(url.lastPathComponent)

        if !FileManager.default.fileExists(atPath: destination.path) {
            try? FileManager.default.copyItem(at: url, to: destination)
        }

        url.stopAccessingSecurityScopedResource()

        addToRecent(destination)
        openDocument(destination)
    }

    private func openDocument(_ url: URL) {
        selectedDocument = url
        navigateToReader = true
    }

    private func addToRecent(_ url: URL) {
        recentDocuments.removeAll { $0.lastPathComponent == url.lastPathComponent }
        recentDocuments.insert(url, at: 0)
        if recentDocuments.count > 20 {
            recentDocuments = Array(recentDocuments.prefix(20))
        }
        saveRecentDocuments()
    }

    private func removeDocuments(at offsets: IndexSet) {
        recentDocuments.remove(atOffsets: offsets)
        saveRecentDocuments()
    }

    private func saveRecentDocuments() {
        let paths = recentDocuments.map { $0.path }
        recentPDFsData = (try? JSONEncoder().encode(paths)) ?? Data()
    }

    private func loadRecentDocuments() {
        guard let paths = try? JSONDecoder().decode([String].self, from: recentPDFsData) else { return }
        recentDocuments = paths.compactMap { path in
            let url = URL(fileURLWithPath: path)
            return FileManager.default.fileExists(atPath: path) ? url : nil
        }
    }
}

struct DocumentPicker: UIViewControllerRepresentable {
    let onPick: (URL) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.pdf])
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (URL) -> Void

        init(onPick: @escaping (URL) -> Void) {
            self.onPick = onPick
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            onPick(url)
        }
    }
}
