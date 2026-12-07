import Foundation

/// Imtihon formati konfiguratsiyasi. Format o'zgarsa (masalan, eski 200 ballik), faqat shu qiymatlar o'zgaradi.
public struct ExamFormat: Codable, Hashable, Identifiable, Sendable {
    public struct Part: Codable, Hashable, Sendable {
        public var section: ExamSection
        public var questionCount: Int
        public var pointsPerQuestion: Double
        public var minutes: Int

        public init(section: ExamSection, questionCount: Int, pointsPerQuestion: Double, minutes: Int) {
            self.section = section
            self.questionCount = questionCount
            self.pointsPerQuestion = pointsPerQuestion
            self.minutes = minutes
        }

        public var maxPoints: Double { Double(questionCount) * pointsPerQuestion }
    }

    public var id: String
    public var nameUz: String
    public var parts: [Part]
    /// Tinglash audiosini necha marta eshitish mumkin.
    public var listeningPlayLimit: Int

    public init(id: String, nameUz: String, parts: [Part], listeningPlayLimit: Int) {
        self.id = id
        self.nameUz = nameUz
        self.parts = parts
        self.listeningPlayLimit = listeningPlayLimit
    }

    public var totalQuestions: Int { parts.reduce(0) { $0 + $1.questionCount } }
    public var totalMinutes: Int { parts.reduce(0) { $0 + $1.minutes } }
    public var maxScore: Double { parts.reduce(0) { $0 + $1.maxPoints } }

    public func part(for section: ExamSection) -> Part? {
        parts.first { $0.section == section }
    }

    /// Hozirgi EPS-TOPIK (CBT): 20 o'qish + 20 tinglash, har biri 2.5 ball, jami 100 ball, 50 daqiqa.
    public static let epsTopik = ExamFormat(
        id: "eps-topik-100",
        nameUz: "EPS-TOPIK (100 ball)",
        parts: [
            Part(section: .reading, questionCount: 20, pointsPerQuestion: 2.5, minutes: 25),
            Part(section: .listening, questionCount: 20, pointsPerQuestion: 2.5, minutes: 25),
        ],
        listeningPlayLimit: 1
    )
}

public enum ExamBuilder {
    /// Har bir bo'lim uchun savollarni tasodifiy tanlaydi; savol turlari tartibi kontentdagidek qoladi
    /// (haqiqiy imtihonda oson savollar boshida bo'ladi).
    public static func build<G: RandomNumberGenerator>(
        format: ExamFormat,
        bank: QuestionBank,
        using generator: inout G
    ) -> [Question] {
        var result: [Question] = []
        for part in format.parts {
            let pool = bank.questions(in: part.section)
            let chosenIndices = Set(Array(pool.indices).shuffled(using: &generator).prefix(part.questionCount))
            result += pool.indices.filter(chosenIndices.contains).map { pool[$0] }
        }
        return result
    }

    public static func build(format: ExamFormat, bank: QuestionBank) -> [Question] {
        var generator = SystemRandomNumberGenerator()
        return build(format: format, bank: bank, using: &generator)
    }
}

public struct ExamScore: Hashable, Sendable {
    public struct SectionScore: Hashable, Sendable {
        public var section: ExamSection
        public var correct: Int
        public var total: Int
        public var points: Double
        public var maxPoints: Double
    }

    public var sections: [SectionScore]

    public var points: Double { sections.reduce(0) { $0 + $1.points } }
    public var maxPoints: Double { sections.reduce(0) { $0 + $1.maxPoints } }
    public var correct: Int { sections.reduce(0) { $0 + $1.correct } }
    public var total: Int { sections.reduce(0) { $0 + $1.total } }

    public func section(_ section: ExamSection) -> SectionScore? {
        sections.first { $0.section == section }
    }

    /// Ball 100 ballik shkalaga keltirilgan (savollar to'liq bo'lmagan qisqa mock uchun ham).
    public var scaledTo100: Double {
        maxPoints > 0 ? points / maxPoints * 100 : 0
    }
}

public enum ExamScorer {
    public static func score(format: ExamFormat, questions: [Question], answers: [String: Int]) -> ExamScore {
        let sections = format.parts.map { part -> ExamScore.SectionScore in
            let sectionQuestions = questions.filter { $0.section == part.section }
            let correct = sectionQuestions.filter { $0.isCorrect(answers[$0.id]) }.count
            return ExamScore.SectionScore(
                section: part.section,
                correct: correct,
                total: sectionQuestions.count,
                points: Double(correct) * part.pointsPerQuestion,
                maxPoints: Double(sectionQuestions.count) * part.pointsPerQuestion
            )
        }
        return ExamScore(sections: sections)
    }
}
