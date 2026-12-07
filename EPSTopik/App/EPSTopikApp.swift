import SwiftData
import SwiftUI

@main
struct EPSTopikApp: App {
    @State private var content = ContentStore()
    @State private var speech = SpeechService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(content)
                .environment(speech)
        }
        .modelContainer(for: [
            StudyCard.self,
            ReviewLog.self,
            QuestionAttempt.self,
            ExamRecord.self,
            DailyActivity.self,
        ])
    }
}
