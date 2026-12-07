import EPSCore
import Foundation
import Observation

/// Ilova bilan birga keladigan kontent (`Content/*.json`). Faqat o'qiladi.
@Observable
final class ContentStore {
    let vocabulary: VocabularyBook
    let questionBank: QuestionBank
    let loadError: String?

    @ObservationIgnored private let wordsById: [String: Word]
    @ObservationIgnored private let questionsById: [String: Question]
    @ObservationIgnored private let unitByWordId: [String: VocabularyUnit]

    init(bundle: Bundle = .main) {
        var failure: String?
        var book = VocabularyBook(version: 0, units: [])
        var bank = QuestionBank(version: 0, questions: [])
        do {
            book = try ContentLoader.decodeVocabulary(from: Self.data(named: "vocabulary", in: bundle))
            bank = try ContentLoader.decodeQuestions(from: Self.data(named: "questions", in: bundle))
        } catch {
            failure = String(describing: error)
        }
        vocabulary = book
        questionBank = bank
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

    func word(_ id: String) -> Word? { wordsById[id] }
    func question(_ id: String) -> Question? { questionsById[id] }
    func unit(forWord id: String) -> VocabularyUnit? { unitByWordId[id] }
    func unit(id: String) -> VocabularyUnit? { vocabulary.units.first { $0.id == id } }

    func questions(in section: ExamSection) -> [Question] { questionBank.questions(in: section) }
    func questions(inUnit unitId: String) -> [Question] { questionBank.questions.filter { $0.unitId == unitId } }

    private static func data(named name: String, in bundle: Bundle) throws -> Data {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: "\(name).json"])
        }
        return try Data(contentsOf: url)
    }
}
