import SwiftUI
import SwiftData

@main
struct iPadReaderApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            SavedWord.self,
            AppSettings.self,
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )

        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])

            // Ensure default settings exist
            let context = container.mainContext
            let descriptor = FetchDescriptor<AppSettings>()
            if (try? context.fetch(descriptor))?.isEmpty ?? true {
                context.insert(AppSettings())
                try? context.save()
            }

            return container
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            MainTabView()
        }
        .modelContainer(sharedModelContainer)
    }
}
