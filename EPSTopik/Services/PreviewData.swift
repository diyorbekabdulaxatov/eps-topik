import SwiftData

/// SwiftUI Preview'lar uchun xotiradagi (diskka yozilmaydigan) ma'lumotlar bazasi.
@MainActor
enum PreviewData {
    static let container: ModelContainer = {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        do {
            return try ModelContainer(
                for: StudyCard.self, ReviewLog.self, QuestionAttempt.self, ExamRecord.self, DailyActivity.self, LessonProgress.self,
                configurations: configuration
            )
        } catch {
            fatalError("Preview konteyneri yaratilmadi: \(error)")
        }
    }()
}
