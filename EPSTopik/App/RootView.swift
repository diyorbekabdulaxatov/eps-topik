import SwiftUI

struct RootView: View {
    @Environment(ContentStore.self) private var content
    @State private var selection: AppTab = .today
    @AppStorage(SettingsKey.onboardingCompleted) private var onboardingCompleted = false

    enum AppTab: Hashable {
        case today, vocabulary, practice, exam, profile
    }

    var body: some View {
        if let error = content.loadError {
            ContentUnavailableView(
                "Kontent yuklanmadi",
                systemImage: "exclamationmark.triangle",
                description: Text(error)
            )
        } else {
            TabView(selection: $selection) {
                TodayView(selectTab: { selection = $0 })
                    .tabItem { Label("Bugun", systemImage: "sun.max.fill") }
                    .tag(AppTab.today)
                VocabularyView()
                    .tabItem { Label("Lug'at", systemImage: "character.book.closed.fill") }
                    .tag(AppTab.vocabulary)
                PracticeView()
                    .tabItem { Label("Mashq", systemImage: "pencil.and.list.clipboard") }
                    .tag(AppTab.practice)
                MockExamView()
                    .tabItem { Label("Imtihon", systemImage: "timer") }
                    .tag(AppTab.exam)
                ProfileView()
                    .tabItem { Label("Profil", systemImage: "person.crop.circle") }
                    .tag(AppTab.profile)
            }
            .fullScreenCover(isPresented: Binding(get: { !onboardingCompleted }, set: { _ in })) {
                OnboardingView { onboardingCompleted = true }
            }
        }
    }
}

#Preview {
    RootView()
        .environment(ContentStore())
        .environment(SpeechService())
        .environment(EntitlementStore())
        .modelContainer(PreviewData.container)
}
