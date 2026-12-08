import EPSCore
import Foundation
import SwiftData

/// Takrorlanadigan element turi.
enum StudyItemKind: String, Codable {
    /// Lug'atdagi so'z.
    case word
    /// Xato javob berilgan savol ("Xatolar daftari").
    case question
}

/// Bitta so'z yoki savolning FSRS holati. Kontent ID'siga (`itemId`) bog'langan,
/// shuning uchun kontent yangilansa ham progress saqlanib qoladi.
@Model
final class StudyCard {
    @Attribute(.unique) var itemId: String
    var kindRaw: String
    var phaseRaw: Int
    var step: Int
    var stability: Double
    var difficulty: Double
    var due: Date
    var lastReview: Date?
    var reps: Int
    var lapses: Int
    var createdAt: Date

    init(itemId: String, kind: StudyItemKind, memory: CardMemory, createdAt: Date = .now) {
        self.itemId = itemId
        self.kindRaw = kind.rawValue
        self.phaseRaw = memory.phase.rawValue
        self.step = memory.step
        self.stability = memory.stability
        self.difficulty = memory.difficulty
        self.due = memory.due
        self.lastReview = memory.lastReview
        self.reps = memory.reps
        self.lapses = memory.lapses
        self.createdAt = createdAt
    }

    var kind: StudyItemKind { StudyItemKind(rawValue: kindRaw) ?? .word }
    var phase: CardPhase { CardPhase(rawValue: phaseRaw) ?? .new }

    var memory: CardMemory {
        get {
            CardMemory(
                phase: phase,
                step: step,
                stability: stability,
                difficulty: difficulty,
                due: due,
                lastReview: lastReview,
                reps: reps,
                lapses: lapses
            )
        }
        set {
            phaseRaw = newValue.phase.rawValue
            step = newValue.step
            stability = newValue.stability
            difficulty = newValue.difficulty
            due = newValue.due
            lastReview = newValue.lastReview
            reps = newValue.reps
            lapses = newValue.lapses
        }
    }
}

/// Har bir baholash yozuvi (keyin FSRS parametrlarini foydalanuvchiga moslash uchun kerak bo'ladi).
@Model
final class ReviewLog {
    var itemId: String
    var kindRaw: String
    var rating: Int
    var date: Date

    init(itemId: String, kind: StudyItemKind, rating: Rating, date: Date) {
        self.itemId = itemId
        self.kindRaw = kind.rawValue
        self.rating = rating.rawValue
        self.date = date
    }
}

enum AttemptMode: String, Codable {
    case practice
    case mistakes
    case exam
    /// Darslar yo'lidagi mashq (bepul kunlik limitga kirmaydi).
    case lesson
}

@Model
final class QuestionAttempt {
    var questionId: String
    var sectionRaw: String
    /// Tanlangan variant; javob berilmagan bo'lsa -1.
    var chosen: Int
    var isCorrect: Bool
    var modeRaw: String
    var date: Date

    init(questionId: String, section: ExamSection, chosen: Int?, isCorrect: Bool, mode: AttemptMode, date: Date) {
        self.questionId = questionId
        self.sectionRaw = section.rawValue
        self.chosen = chosen ?? -1
        self.isCorrect = isCorrect
        self.modeRaw = mode.rawValue
        self.date = date
    }

    var section: ExamSection { ExamSection(rawValue: sectionRaw) ?? .reading }
}

@Model
final class ExamRecord {
    var date: Date
    var formatId: String
    var points: Double
    var maxPoints: Double
    var readingCorrect: Int
    var readingTotal: Int
    var listeningCorrect: Int
    var listeningTotal: Int
    var durationSeconds: Int
    /// `ExamRecord.Sheet` JSON: savollar tartibi va javoblar (natijani qayta ko'rish uchun).
    var sheetData: Data

    struct Sheet: Codable {
        var questionIds: [String]
        var answers: [String: Int]
    }

    init(date: Date, formatId: String, score: ExamScore, durationSeconds: Int, sheet: Sheet) {
        self.date = date
        self.formatId = formatId
        self.points = score.points
        self.maxPoints = score.maxPoints
        self.readingCorrect = score.section(.reading)?.correct ?? 0
        self.readingTotal = score.section(.reading)?.total ?? 0
        self.listeningCorrect = score.section(.listening)?.correct ?? 0
        self.listeningTotal = score.section(.listening)?.total ?? 0
        self.durationSeconds = durationSeconds
        self.sheetData = (try? JSONEncoder().encode(sheet)) ?? Data()
    }

    var sheet: Sheet? { try? JSONDecoder().decode(Sheet.self, from: sheetData) }
    var scaledTo100: Double { maxPoints > 0 ? points / maxPoints * 100 : 0 }
}

/// Kunlik faollik: streak va statistika uchun.
@Model
final class DailyActivity {
    @Attribute(.unique) var day: Date
    var reviews: Int
    var answers: Int
    /// Shu kuni to'plangan XP (kunlik maqsad va daraja uchun).
    var xp: Int = 0

    init(day: Date, reviews: Int = 0, answers: Int = 0, xp: Int = 0) {
        self.day = day
        self.reviews = reviews
        self.answers = answers
        self.xp = xp
    }
}

/// Darslar yo'lidagi natija.
@Model
final class LessonProgress {
    @Attribute(.unique) var lessonId: String
    /// Eng yaxshi natija bo'yicha yulduzlar (0...3).
    var stars: Int
    var bestCorrect: Int
    var total: Int
    var attempts: Int
    var completedAt: Date?

    init(lessonId: String) {
        self.lessonId = lessonId
        self.stars = 0
        self.bestCorrect = 0
        self.total = 0
        self.attempts = 0
    }
}
