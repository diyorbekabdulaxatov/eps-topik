import Foundation

/// XP qoidalari: har bir harakat uchun beriladigan ball.
public enum XPRules {
    public static func review(_ rating: Rating) -> Int { rating >= .good ? 2 : 1 }
    public static func answer(correct: Bool) -> Int { correct ? 5 : 1 }
    public static func lessonCompleted(stars: Int) -> Int { stars > 0 ? 20 + stars * 10 : 5 }
    public static let hangeulLessonCompleted = 30
    public static let mockExamCompleted = 50
    public static let defaultDailyGoal = 50
}

public struct PlayerLevel: Hashable, Sendable {
    public var level: Int
    public var titleUz: String
    public var currentXP: Int
    /// Shu daraja boshlanadigan XP.
    public var levelStartXP: Int
    /// Keyingi daraja uchun kerakli XP; oxirgi darajada `nil`.
    public var nextLevelXP: Int?

    public var progress: Double {
        guard let next = nextLevelXP, next > levelStartXP else { return 1 }
        return Double(currentXP - levelStartXP) / Double(next - levelStartXP)
    }

    public static let thresholds = [0, 100, 250, 500, 850, 1_300, 1_900, 2_600, 3_500, 4_600]
    public static let titles = [
        "Boshlovchi", "Harf ustasi", "So'z yig'uvchi", "Gap tuzuvchi", "Suhbatdosh",
        "Tinglovchi", "Kitobxon", "Ishchi koreys", "Imtihon nomzodi", "Imtihonga tayyor",
    ]

    public static func forXP(_ xp: Int) -> PlayerLevel {
        let index = (thresholds.lastIndex { $0 <= max(xp, 0) }) ?? 0
        return PlayerLevel(
            level: index + 1,
            titleUz: titles[index],
            currentXP: xp,
            levelStartXP: thresholds[index],
            nextLevelXP: index + 1 < thresholds.count ? thresholds[index + 1] : nil
        )
    }
}

public struct Achievement: Hashable, Identifiable, Sendable {
    public var id: String
    public var titleUz: String
    public var detailUz: String
    public var symbol: String
}

public enum Achievements {
    public struct Stats: Sendable {
        public var longestStreak: Int
        public var learnedWords: Int
        public var completedLessons: Int
        public var perfectLessons: Int
        public var bestMockScore: Double?
        public var hangeulCompleted: Bool

        public init(longestStreak: Int = 0, learnedWords: Int = 0, completedLessons: Int = 0, perfectLessons: Int = 0, bestMockScore: Double? = nil, hangeulCompleted: Bool = false) {
            self.longestStreak = longestStreak
            self.learnedWords = learnedWords
            self.completedLessons = completedLessons
            self.perfectLessons = perfectLessons
            self.bestMockScore = bestMockScore
            self.hangeulCompleted = hangeulCompleted
        }
    }

    public static let all: [(Achievement, (Stats) -> Bool)] = [
        (Achievement(id: "hangeul", titleUz: "Alifbo ustasi", detailUz: "Hangeul kursini tugatish", symbol: "character.textbox"), { $0.hangeulCompleted }),
        (Achievement(id: "lesson1", titleUz: "Birinchi qadam", detailUz: "Birinchi darsni o'tish", symbol: "flag.fill"), { $0.completedLessons >= 1 }),
        (Achievement(id: "lesson5", titleUz: "Yo'lda", detailUz: "5 ta darsni o'tish", symbol: "map.fill"), { $0.completedLessons >= 5 }),
        (Achievement(id: "perfect", titleUz: "Mukammal", detailUz: "Darsni 3 yulduz bilan o'tish", symbol: "star.fill"), { $0.perfectLessons >= 1 }),
        (Achievement(id: "streak3", titleUz: "Uch kun ketma-ket", detailUz: "3 kunlik seriya", symbol: "flame"), { $0.longestStreak >= 3 }),
        (Achievement(id: "streak7", titleUz: "Bir hafta", detailUz: "7 kunlik seriya", symbol: "flame.fill"), { $0.longestStreak >= 7 }),
        (Achievement(id: "streak30", titleUz: "Temir iroda", detailUz: "30 kunlik seriya", symbol: "bolt.heart.fill"), { $0.longestStreak >= 30 }),
        (Achievement(id: "words50", titleUz: "50 so'z", detailUz: "50 ta so'zni o'rganish", symbol: "text.book.closed.fill"), { $0.learnedWords >= 50 }),
        (Achievement(id: "words150", titleUz: "150 so'z", detailUz: "150 ta so'zni o'rganish", symbol: "books.vertical.fill"), { $0.learnedWords >= 150 }),
        (Achievement(id: "mock60", titleUz: "Chegaradan o'tdim", detailUz: "Mock imtihonda 60+ ball", symbol: "checkmark.seal.fill"), { ($0.bestMockScore ?? 0) >= 60 }),
        (Achievement(id: "mock80", titleUz: "Raqobatbardosh", detailUz: "Mock imtihonda 80+ ball", symbol: "trophy.fill"), { ($0.bestMockScore ?? 0) >= 80 }),
    ]

    public static func unlocked(for stats: Stats) -> Set<String> {
        Set(all.filter { $0.1(stats) }.map(\.0.id))
    }
}

/// Mavzular bo'yicha aniqlik: eng zaif mavzularni topish.
public enum WeakTopicAnalyzer {
    public struct Answer: Sendable {
        public var unitId: String
        public var isCorrect: Bool

        public init(unitId: String, isCorrect: Bool) {
            self.unitId = unitId
            self.isCorrect = isCorrect
        }
    }

    public struct Topic: Hashable, Sendable {
        public var unitId: String
        public var correct: Int
        public var total: Int
        public var accuracy: Double { total > 0 ? Double(correct) / Double(total) : 0 }
    }

    /// Kamida `minimumAnswers` ta javob bo'lgan mavzular, aniqligi pastdan yuqoriga.
    public static func weakest(_ answers: [Answer], minimumAnswers: Int = 3, limit: Int = 3) -> [Topic] {
        var stats: [String: (correct: Int, total: Int)] = [:]
        for answer in answers {
            var entry = stats[answer.unitId] ?? (0, 0)
            entry.total += 1
            if answer.isCorrect { entry.correct += 1 }
            stats[answer.unitId] = entry
        }
        return stats
            .filter { $0.value.total >= minimumAnswers }
            .map { Topic(unitId: $0.key, correct: $0.value.correct, total: $0.value.total) }
            .filter { $0.accuracy < 0.8 }
            .sorted { ($0.accuracy, $0.unitId) < ($1.accuracy, $1.unitId) }
            .prefix(limit)
            .map { $0 }
    }
}

extension ScoreEstimator {
    /// Bepul foydalanuvchiga ko'rsatiladigan oraliq, masalan 53 → (50, 60).
    public static func range(for score: Double) -> ClosedRange<Int> {
        let lower = min(90, max(0, Int(score / 10) * 10))
        return lower...(lower + 10)
    }
}
