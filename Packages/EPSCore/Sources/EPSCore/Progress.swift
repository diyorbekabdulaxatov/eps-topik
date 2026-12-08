import Foundation

public enum StreakCalculator {
    /// Ketma-ket faol kunlar soni. Bugun hali o'qilmagan bo'lsa, kechagi kungacha hisoblanadi
    /// (streak kun oxirigacha "yonib turadi").
    public static func currentStreak(activeDays: Set<Date>, today: Date, calendar: Calendar = .current) -> Int {
        let days = Set(activeDays.map { calendar.startOfDay(for: $0) })
        var cursor = calendar.startOfDay(for: today)
        if !days.contains(cursor) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: cursor), days.contains(yesterday) else {
                return 0
            }
            cursor = yesterday
        }
        var streak = 0
        while days.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    public static func longestStreak(activeDays: Set<Date>, calendar: Calendar = .current) -> Int {
        let days = Set(activeDays.map { calendar.startOfDay(for: $0) }).sorted()
        var longest = 0
        var current = 0
        var previous: Date?
        for day in days {
            if let previous, calendar.date(byAdding: .day, value: 1, to: previous) == day {
                current += 1
            } else {
                current = 1
            }
            longest = max(longest, current)
            previous = day
        }
        return longest
    }
}

/// Oxirgi javoblar asosida taxminiy ballni hisoblaydi ("hozir imtihon bo'lsa ~68/100").
public enum ScoreEstimator {
    public struct Answer: Sendable {
        public var section: ExamSection
        public var isCorrect: Bool
        public var date: Date

        public init(section: ExamSection, isCorrect: Bool, date: Date) {
            self.section = section
            self.isCorrect = isCorrect
            self.date = date
        }
    }

    /// Har bir bo'lim uchun kamida shuncha javob bo'lmasa, bashorat qilinmaydi.
    public static let minimumAnswersPerSection = 10

    /// - Parameter recentLimit: har bo'limdan eng oxirgi nechta javob hisobga olinadi.
    public static func estimate(answers: [Answer], format: ExamFormat = .epsTopik, recentLimit: Int = 60) -> Double? {
        var total = 0.0
        for part in format.parts {
            let recent = answers
                .filter { $0.section == part.section }
                .sorted { $0.date > $1.date }
                .prefix(recentLimit)
            guard recent.count >= minimumAnswersPerSection else { return nil }
            let accuracy = Double(recent.filter(\.isCorrect).count) / Double(recent.count)
            total += accuracy * part.maxPoints
        }
        return format.maxScore > 0 ? total / format.maxScore * 100 : nil
    }
}
