import EPSCore
import Foundation
import SwiftData

/// SwiftData ustidagi o'quv mantiqi: baholash, javoblarni yozish, navbat tuzish.
@MainActor
struct StudyStore {
    let context: ModelContext
    var scheduler = FSRSScheduler()
    var calendar = Calendar.current

    // MARK: Kartochkalar

    func card(for itemId: String) -> StudyCard? {
        var descriptor = FetchDescriptor<StudyCard>(predicate: #Predicate { $0.itemId == itemId })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    func memory(for itemId: String, now: Date = .now) -> CardMemory {
        card(for: itemId)?.memory ?? .new(at: now)
    }

    /// Kartochkani baholaydi va yangi holatini qaytaradi.
    @discardableResult
    func review(itemId: String, kind: StudyItemKind, rating: Rating, now: Date = .now) -> CardMemory {
        let target: StudyCard
        if let existing = card(for: itemId) {
            target = existing
        } else {
            target = StudyCard(itemId: itemId, kind: kind, memory: .new(at: now), createdAt: now)
            context.insert(target)
        }
        let next = scheduler.review(target.memory, rating: rating, at: now)
        target.memory = next
        context.insert(ReviewLog(itemId: itemId, kind: kind, rating: rating, date: now))
        bumpActivity(now: now, reviews: 1, xp: kind == .word ? XPRules.review(rating) : 0)
        save()
        return next
    }

    // MARK: Savollar

    /// Javobni yozadi. Xato javob savolni "Xatolar daftari"ga qo'shadi; daftardagi savolga
    /// to'g'ri javob berilsa, u keyinroq takrorlanadi.
    func recordAnswer(to question: Question, chosen: Int?, mode: AttemptMode, now: Date = .now) {
        let correct = question.isCorrect(chosen)
        // Dars ichida yaratilgan lug'at savollari bankda yo'q: faqat XP beriladi.
        if LessonQuizBuilder.isGenerated(question) {
            bumpActivity(now: now, answers: 1, xp: XPRules.answer(correct: correct))
            save()
            return
        }
        context.insert(QuestionAttempt(
            questionId: question.id,
            section: question.section,
            chosen: chosen,
            isCorrect: correct,
            mode: mode,
            date: now
        ))
        bumpActivity(now: now, answers: 1, xp: mode == .exam ? 0 : XPRules.answer(correct: correct))

        if !correct {
            review(itemId: question.id, kind: .question, rating: .again, now: now)
        } else if card(for: question.id) != nil {
            review(itemId: question.id, kind: .question, rating: .good, now: now)
        } else {
            save()
        }
    }

    @discardableResult
    func saveExam(format: ExamFormat, questions: [Question], answers: [String: Int], startedAt: Date, now: Date = .now) -> ExamRecord {
        for question in questions {
            recordAnswer(to: question, chosen: answers[question.id], mode: .exam, now: now)
        }
        let score = ExamScorer.score(format: format, questions: questions, answers: answers)
        let record = ExamRecord(
            date: now,
            formatId: format.id,
            score: score,
            durationSeconds: Int(now.timeIntervalSince(startedAt)),
            sheet: .init(questionIds: questions.map(\.id), answers: answers)
        )
        context.insert(record)
        bumpActivity(now: now, xp: XPRules.mockExamCompleted)
        save()
        return record
    }

    // MARK: Darslar va XP

    /// Dars natijasini saqlaydi (eng yaxshisi qoladi) va XP beradi.
    /// - Returns: berilgan XP.
    @discardableResult
    func completeLesson(_ lesson: Lesson, correct: Int, total: Int, now: Date = .now) -> Int {
        let lessonId = lesson.id
        var descriptor = FetchDescriptor<LessonProgress>(predicate: #Predicate { $0.lessonId == lessonId })
        descriptor.fetchLimit = 1
        let progress: LessonProgress
        if let existing = try? context.fetch(descriptor).first {
            progress = existing
        } else {
            progress = LessonProgress(lessonId: lessonId)
            context.insert(progress)
        }
        let stars = LessonScoring.stars(correct: correct, total: total)
        let isFirstPass = progress.stars == 0 && stars > 0
        progress.attempts += 1
        if stars > progress.stars || (stars == progress.stars && correct > progress.bestCorrect) {
            progress.stars = stars
            progress.bestCorrect = correct
            progress.total = total
        }
        if stars > 0 && progress.completedAt == nil {
            progress.completedAt = now
        }
        // To'liq XP faqat birinchi o'tishda; qayta o'tish uchun kichik bonus.
        let xp = isFirstPass ? XPRules.lessonCompleted(stars: stars) : 5
        bumpActivity(now: now, xp: xp)
        save()
        return xp
    }

    func awardXP(_ amount: Int, now: Date = .now) {
        bumpActivity(now: now, xp: amount)
        save()
    }

    /// Dars so'zlarini takrorlash tizimiga qo'shadi (dars ichida tanishilgan so'zlar).
    func introduceWords(_ ids: [String], now: Date = .now) {
        for id in ids where card(for: id) == nil {
            let newCard = StudyCard(itemId: id, kind: .word, memory: .new(at: now), createdAt: now)
            newCard.memory = scheduler.review(newCard.memory, rating: .good, at: now)
            context.insert(newCard)
        }
        save()
    }

    // MARK: Navbatlar

    static func vocabularyQueue(
        wordIds: [String],
        cards: [StudyCard],
        newPerDay: Int,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> StudyPlanner.Queue {
        let wordCards = cards.filter { $0.kind == .word }
        let memories = Dictionary(wordCards.map { ($0.itemId, $0.memory) }, uniquingKeysWith: { first, _ in first })
        let startOfDay = calendar.startOfDay(for: now)
        let introducedToday = wordCards.filter { $0.createdAt >= startOfDay }.count
        return StudyPlanner(newCardsPerDay: newPerDay)
            .queue(orderedIds: wordIds, memories: memories, now: now, introducedToday: introducedToday)
    }

    /// Xatolar daftaridan hozir takrorlanishi kerak bo'lgan savollar.
    static func dueMistakeIds(cards: [StudyCard], now: Date = .now) -> [String] {
        cards
            .filter { $0.kind == .question && $0.due <= now.addingTimeInterval(20 * 60) }
            .sorted { $0.due < $1.due }
            .map(\.itemId)
    }

    // MARK: Faollik

    static func activeDays(_ activities: [DailyActivity]) -> Set<Date> {
        Set(activities.filter { $0.reviews + $0.answers + $0.xp > 0 }.map(\.day))
    }

    func resetAllProgress() {
        try? context.delete(model: StudyCard.self)
        try? context.delete(model: ReviewLog.self)
        try? context.delete(model: QuestionAttempt.self)
        try? context.delete(model: ExamRecord.self)
        try? context.delete(model: DailyActivity.self)
        try? context.delete(model: LessonProgress.self)
        save()
    }

    private func bumpActivity(now: Date, reviews: Int = 0, answers: Int = 0, xp: Int = 0) {
        let day = calendar.startOfDay(for: now)
        var descriptor = FetchDescriptor<DailyActivity>(predicate: #Predicate { $0.day == day })
        descriptor.fetchLimit = 1
        if let activity = try? context.fetch(descriptor).first {
            activity.reviews += reviews
            activity.answers += answers
            activity.xp += xp
        } else {
            context.insert(DailyActivity(day: day, reviews: reviews, answers: answers, xp: xp))
        }
    }

    private func save() {
        do {
            try context.save()
        } catch {
            assertionFailure("SwiftData saqlashda xato: \(error)")
        }
    }
}
