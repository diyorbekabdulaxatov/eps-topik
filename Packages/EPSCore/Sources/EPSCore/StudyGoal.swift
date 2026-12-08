import Foundation

/// EPS-TOPIK sohalari. Minimal ball chegarasi soha bo'yicha farq qiladi.
public enum EPSSector: String, Codable, CaseIterable, Identifiable, Sendable {
    case manufacturing
    case construction
    case agriculture
    case fishery
    case service

    public var id: String { rawValue }

    public var titleUz: String {
        switch self {
        case .manufacturing: "Ishlab chiqarish"
        case .construction: "Qurilish"
        case .agriculture: "Qishloq xo'jaligi va chorvachilik"
        case .fishery: "Baliqchilik"
        case .service: "Xizmat ko'rsatish"
        }
    }

    public var symbol: String {
        switch self {
        case .manufacturing: "gearshape.2.fill"
        case .construction: "hammer.fill"
        case .agriculture: "leaf.fill"
        case .fishery: "fish.fill"
        case .service: "person.2.fill"
        }
    }

    /// Taxminiy minimal chegara (100 ballik): ishlab chiqarish ~60, boshqalar ~45.
    /// Undan yuqorilar ball bo'yicha saralanadi.
    public var minimumScore: Int {
        self == .manufacturing ? 60 : 45
    }
}

public enum StudyGoal {
    /// Imtihongacha qolgan kunlar (bugun hisobga olinmaydi). O'tib ketgan sana uchun 0.
    public static func daysUntil(_ examDate: Date, from now: Date, calendar: Calendar = .current) -> Int {
        let start = calendar.startOfDay(for: now)
        let end = calendar.startOfDay(for: examDate)
        return max(0, calendar.dateComponents([.day], from: start, to: end).day ?? 0)
    }

    /// Imtihongacha barcha so'zlarni o'rganib, oxirgi 2 haftani takrorlashga qoldirish uchun
    /// kuniga nechta yangi so'z kerakligi. Natija 5...30 oralig'ida, 5 ga yaxlitlangan.
    public static func recommendedNewWordsPerDay(remainingWords: Int, daysLeft: Int) -> Int {
        guard remainingWords > 0 else { return 5 }
        let studyDays = max(daysLeft - 14, 7)
        let raw = Double(remainingWords) / Double(studyDays)
        let rounded = Int((raw / 5).rounded(.up)) * 5
        return min(max(rounded, 5), 30)
    }
}

/// Bepul va Premium qatlam chegaralari (rejadagi jadval asosida).
/// Bepul qism haqiqatan foydali (Hangeul + dastlabki darslar), Premium esa to'liq yo'lni ochadi.
public struct AccessPolicy: Hashable, Sendable {
    /// Bepul darslar va lug'at bo'limlari soni (darslar bo'limlarga bog'langan).
    public var freeUnitCount: Int
    public var freeQuestionsPerDay: Int
    public var freeMockExams: Int

    public init(freeUnitCount: Int = 3, freeQuestionsPerDay: Int = 20, freeMockExams: Int = 1) {
        self.freeUnitCount = freeUnitCount
        self.freeQuestionsPerDay = freeQuestionsPerDay
        self.freeMockExams = freeMockExams
    }

    public static let standard = AccessPolicy()

    public func isLessonLocked(number: Int, isPremium: Bool) -> Bool {
        !isPremium && number > freeUnitCount
    }

    public func isUnitLocked(number: Int, isPremium: Bool) -> Bool {
        !isPremium && number > freeUnitCount
    }

    /// Bugun yana nechta savol yechish mumkin; `nil` = cheklanmagan.
    public func remainingQuestions(answeredToday: Int, isPremium: Bool) -> Int? {
        isPremium ? nil : max(0, freeQuestionsPerDay - answeredToday)
    }

    public func canStartMockExam(examsTaken: Int, isPremium: Bool) -> Bool {
        isPremium || examsTaken < freeMockExams
    }
}
