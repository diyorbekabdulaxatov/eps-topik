import SwiftData
import SwiftUI

@main
struct EPSTopikApp: App {
    @State private var content = ContentStore()
    @State private var speech = SpeechService()
    @State private var entitlements = EntitlementStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(content)
                .environment(speech)
                .environment(entitlements)
                .task { await entitlements.start() }
        }
        .modelContainer(for: [
            StudyCard.self,
            ReviewLog.self,
            QuestionAttempt.self,
            ExamRecord.self,
            DailyActivity.self,
            LessonProgress.self,
        ])
    }
}
