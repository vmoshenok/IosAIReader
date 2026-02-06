import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                LibraryView()
            }
            .tabItem {
                Label("Library", systemImage: "books.vertical")
            }
            .tag(0)

            NavigationStack {
                WordListView()
            }
            .tabItem {
                Label("Words", systemImage: "character.book.closed")
            }
            .tag(1)

            NavigationStack {
                QuizView()
            }
            .tabItem {
                Label("Quiz", systemImage: "brain.head.profile")
            }
            .tag(2)

            NavigationStack {
                SettingsView()
            }
            .tabItem {
                Label("Settings", systemImage: "gear")
            }
            .tag(3)
        }
    }
}
