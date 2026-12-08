import EPSCore
import Foundation

/// `@AppStorage` kalitlari.
enum SettingsKey {
    static let newWordsPerDay = "settings.newWordsPerDay"
    static let speechRate = "settings.speechRate"
    static let autoPlayAudio = "settings.autoPlayAudio"
    static let onboardingCompleted = "onboarding.completed"
    static let sector = "goal.sector"
    /// `Date.timeIntervalSinceReferenceDate`; 0 = sana belgilanmagan.
    static let examDate = "goal.examDate"
    static let knowsHangeul = "goal.knowsHangeul"
    /// Tugatilgan Hangeul darslari ID'lari, vergul bilan.
    static let hangeulCompleted = "hangeul.completedLessons"
    static let dailyGoalXP = "goal.dailyXP"
    #if DEBUG
    static let debugPremium = "debug.premium"
    #endif
}

enum SettingsDefault {
    static let newWordsPerDay = 10
    static let speechRate = SpeechService.defaultRate
    static let autoPlayAudio = true
    static let sector = EPSSector.manufacturing.rawValue
}

extension Double {
    /// `examDate` sozlamasini `Date?` ga aylantiradi.
    var storedDate: Date? { self > 0 ? Date(timeIntervalSinceReferenceDate: self) : nil }
}

extension String {
    /// Vergul bilan ajratilgan ID'lar to'plami (`@AppStorage` uchun).
    var idSet: Set<String> { Set(split(separator: ",").map(String.init)) }
}

extension Set where Element == String {
    var joinedIds: String { sorted().joined(separator: ",") }
}
