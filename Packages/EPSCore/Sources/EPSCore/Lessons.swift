import Foundation

/// `Content/lessons.json`: ketma-ket o'tiladigan mavzuli darslar.
/// Har bir dars lug'at bo'limiga (`unitId`) bog'langan: so'zlar va savollar o'sha yerdan olinadi.
public struct LessonCourse: Codable, Hashable, Sendable {
    public var version: Int
    public var lessons: [Lesson]

    public init(version: Int, lessons: [Lesson]) {
        self.version = version
        self.lessons = lessons
    }
}

public struct Lesson: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var number: Int
    public var unitId: String
    public var titleKo: String
    public var titleUz: String
    public var goalUz: String
    public var grammar: [GrammarPoint]
    public var dialogue: Dialogue

    public init(id: String, number: Int, unitId: String, titleKo: String, titleUz: String, goalUz: String, grammar: [GrammarPoint], dialogue: Dialogue) {
        self.id = id
        self.number = number
        self.unitId = unitId
        self.titleKo = titleKo
        self.titleUz = titleUz
        self.goalUz = goalUz
        self.grammar = grammar
        self.dialogue = dialogue
    }
}

public struct GrammarPoint: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    /// Masalan `N은/는`, `-아요/어요`.
    public var pattern: String
    public var titleUz: String
    public var explanationUz: String
    public var examples: [Example]

    public init(id: String, pattern: String, titleUz: String, explanationUz: String, examples: [Example]) {
        self.id = id
        self.pattern = pattern
        self.titleUz = titleUz
        self.explanationUz = explanationUz
        self.examples = examples
    }
}

public struct Dialogue: Codable, Hashable, Sendable {
    public struct Line: Codable, Hashable, Sendable {
        public var speaker: ScriptLine.Speaker
        public var ko: String
        public var uz: String

        public init(speaker: ScriptLine.Speaker, ko: String, uz: String) {
            self.speaker = speaker
            self.ko = ko
            self.uz = uz
        }
    }

    public var titleUz: String
    public var lines: [Line]

    public init(titleUz: String, lines: [Line]) {
        self.titleUz = titleUz
        self.lines = lines
    }

    public var script: [ScriptLine] { lines.map { ScriptLine(speaker: $0.speaker, text: $0.ko) } }
}

public enum LessonScoring {
    /// Keyingi dars ochilishi uchun minimal natija.
    public static let passRatio = 0.7

    /// 70% → 1 yulduz, 85% → 2, 100% → 3. O'tmagan bo'lsa 0.
    public static func stars(correct: Int, total: Int) -> Int {
        guard total > 0 else { return 0 }
        let ratio = Double(correct) / Double(total)
        switch ratio {
        case 1...: return 3
        case 0.85..<1: return 2
        case passRatio..<0.85: return 1
        default: return 0
        }
    }

    /// Dars ochiqmi: birinchi dars doim ochiq, keyingisi oldingisi o'tilganda.
    public static func isUnlocked(_ lesson: Lesson, starsByLessonId: [String: Int], in course: LessonCourse) -> Bool {
        guard let index = course.lessons.firstIndex(where: { $0.id == lesson.id }) else { return false }
        guard index > 0 else { return true }
        return (starsByLessonId[course.lessons[index - 1].id] ?? 0) > 0
    }
}

/// Dars oxiridagi mashq: lug'at savollari (so'z → tarjima, tarjima → so'z) + bankdagi mavzu savollari.
public enum LessonQuizBuilder {
    public static let vocabularyQuestionCount = 6
    public static let bankQuestionCount = 4

    public static func build<G: RandomNumberGenerator>(
        lesson: Lesson,
        unit: VocabularyUnit,
        bank: QuestionBank,
        using generator: inout G
    ) -> [Question] {
        let words = unit.words.shuffled(using: &generator)
        var questions: [Question] = []
        for (index, word) in words.prefix(vocabularyQuestionCount).enumerated() {
            let koreanToUzbek = index.isMultiple(of: 2)
            let distractors = unit.words
                .filter { $0.id != word.id && $0.uz != word.uz && $0.ko != word.ko }
                .shuffled(using: &generator)
                .prefix(3)
            guard distractors.count == 3 else { continue }
            var options = Array(distractors) + [word]
            options.shuffle(using: &generator)
            let answer = options.firstIndex(of: word) ?? 0
            questions.append(Question(
                id: "lesson.\(lesson.id).\(word.id).\(koreanToUzbek ? "ko-uz" : "uz-ko")",
                section: .reading,
                type: "lesson-vocabulary",
                unitId: unit.id,
                instruction: koreanToUzbek
                    ? Instruction(ko: "알맞은 뜻을 고르십시오.", uz: "So'zning to'g'ri tarjimasini tanlang.")
                    : Instruction(ko: "알맞은 단어를 고르십시오.", uz: "Tarjimaga mos koreyscha so'zni tanlang."),
                passage: koreanToUzbek ? word.ko : word.uz,
                choices: options.map { Choice(text: koreanToUzbek ? $0.uz : $0.ko) },
                answer: answer,
                explanation: "\(word.ko) — \(word.uz)." + (word.example.map { " Misol: \($0.ko) — \($0.uz)" } ?? "")
            ))
        }
        let unitQuestions = bank.questions
            .filter { $0.unitId == unit.id }
            .shuffled(using: &generator)
            .prefix(bankQuestionCount)
        return questions + unitQuestions
    }

    public static func build(lesson: Lesson, unit: VocabularyUnit, bank: QuestionBank) -> [Question] {
        var generator = SystemRandomNumberGenerator()
        return build(lesson: lesson, unit: unit, bank: bank, using: &generator)
    }

    /// Lug'at savoli (bankda yo'q, faqat dars ichida yaratilgan) ekanini aniqlaydi.
    public static func isGenerated(_ question: Question) -> Bool {
        question.type == "lesson-vocabulary"
    }
}
