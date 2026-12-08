import EPSCore
import Foundation
import Observation

/// Ilova bilan birga keladigan kontent (`Content/*.json`). Faqat o'qiladi.
@Observable
final class ContentStore {
    let vocabulary: VocabularyBook
    let questionBank: QuestionBank
    let hangeul: HangeulCourse
    let lessons: LessonCourse
    let loadError: String?

    @ObservationIgnored private let wordsById: [String: Word]
    @ObservationIgnored private let questionsById: [String: Question]
    @ObservationIgnored private let unitByWordId: [String: VocabularyUnit]

    init(bundle: Bundle = .main) {
        var failure: String?
        var book = VocabularyBook(version: 0, units: [])
        var bank = QuestionBank(version: 0, questions: [])
        var course = HangeulCourse(version: 0, lessons: [])
        var lessonCourse = LessonCourse(version: 0, lessons: [])
        do {
            book = try ContentLoader.decodeVocabulary(from: Self.data(named: "vocabulary", in: bundle))
            bank = try ContentLoader.decodeQuestions(from: Self.data(named: "questions", in: bundle))
            course = try JSONDecoder().decode(HangeulCourse.self, from: Self.data(named: "hangeul", in: bundle))
            lessonCourse = try JSONDecoder().decode(LessonCourse.self, from: Self.data(named: "lessons", in: bundle))
        } catch {
            failure = String(describing: error)
        }
        vocabulary = book
        questionBank = bank
        hangeul = course
        lessons = lessonCourse
        loadError = failure
        wordsById = Dictionary(uniqueKeysWithValues: book.allWords.map { ($0.id, $0) })
        questionsById = Dictionary(uniqueKeysWithValues: bank.questions.map { ($0.id, $0) })
        var units: [String: VocabularyUnit] = [:]
        for unit in book.units {
            for word in unit.words { units[word.id] = unit }
        }
        unitByWordId = units
    }

    var units: [VocabularyUnit] { vocabulary.units }
    var allWordIds: [String] { vocabulary.allWords.map(\.id) }

    /// Foydalanuvchiga ochiq bo'limlardagi so'zlar (bepul qatlamda faqat dastlabki bo'limlar).
    func availableWordIds(isPremium: Bool, policy: AccessPolicy = .standard) -> [String] {
        vocabulary.units
            .filter { !policy.isUnitLocked(number: $0.number, isPremium: isPremium) }
            .flatMap { $0.words.map(\.id) }
    }

    /// Hangeul darsi uchun mashq: shu va oldingi darslar harflari variant sifatida ishlatiladi.
    func hangeulPool(upTo lesson: HangeulLesson) -> [HangeulLetter] {
        hangeul.lessons.filter { $0.number <= lesson.number }.flatMap(\.letters)
    }

    func word(_ id: String) -> Word? { wordsById[id] }
    func question(_ id: String) -> Question? { questionsById[id] }
    func unit(forWord id: String) -> VocabularyUnit? { unitByWordId[id] }
    func unit(id: String) -> VocabularyUnit? { vocabulary.units.first { $0.id == id } }

    func lesson(id: String) -> Lesson? { lessons.lessons.first { $0.id == id } }

    func questions(in section: ExamSection) -> [Question] { questionBank.questions(in: section) }
    func questions(inUnit unitId: String) -> [Question] { questionBank.questions.filter { $0.unitId == unitId } }

    private static func data(named name: String, in bundle: Bundle) throws -> Data {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: "\(name).json"])
        }
        return try Data(contentsOf: url)
    }
}
