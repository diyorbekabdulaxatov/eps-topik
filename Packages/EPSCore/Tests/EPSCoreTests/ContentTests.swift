import XCTest
@testable import EPSCore

/// Repodagi haqiqiy kontent fayllarini tekshiradi (`Content/`).
final class ContentTests: XCTestCase {
    static let contentDirectory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // EPSCoreTests
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent() // EPSCore
        .deletingLastPathComponent() // Packages
        .deletingLastPathComponent() // repo
        .appendingPathComponent("Content")

    static func loadBook() throws -> VocabularyBook {
        try ContentLoader.decodeVocabulary(from: Data(contentsOf: Self.contentDirectory.appendingPathComponent("vocabulary.json")))
    }

    static func loadBank() throws -> QuestionBank {
        try ContentLoader.decodeQuestions(from: Data(contentsOf: Self.contentDirectory.appendingPathComponent("questions.json")))
    }

    func testVocabularyIsValid() throws {
        let book = try Self.loadBook()
        XCTAssertEqual(ContentValidator.validate(book), [])
        XCTAssertGreaterThanOrEqual(book.allWords.count, 100)
    }

    func testQuestionsAreValid() throws {
        let book = try Self.loadBook()
        let bank = try Self.loadBank()
        XCTAssertEqual(ContentValidator.validate(bank, unitIds: Set(book.units.map(\.id))), [])
    }

    func testQuestionBankCoversOneFullMockExam() throws {
        let bank = try Self.loadBank()
        for part in ExamFormat.epsTopik.parts {
            XCTAssertGreaterThanOrEqual(bank.questions(in: part.section).count, part.questionCount, part.section.rawValue)
        }
    }

    func testAnswerPositionsAreBalanced() throws {
        let bank = try Self.loadBank()
        var counts = [0, 0, 0, 0]
        for question in bank.questions { counts[question.answer] += 1 }
        let expected = Double(bank.questions.count) / 4
        for count in counts {
            XCTAssertLessThan(abs(Double(count) - expected), expected * 0.5, "javoblar bir joyga yig'ilmasin: \(counts)")
        }
    }
}
