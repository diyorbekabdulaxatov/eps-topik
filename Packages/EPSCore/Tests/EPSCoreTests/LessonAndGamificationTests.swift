import XCTest
@testable import EPSCore

final class LessonTests: XCTestCase {
    func loadCourse() throws -> LessonCourse {
        let url = ContentTests.contentDirectory.appendingPathComponent("lessons.json")
        return try JSONDecoder().decode(LessonCourse.self, from: Data(contentsOf: url))
    }

    func testLessonsFileIsValid() throws {
        let course = try loadCourse()
        let book = try ContentTests.loadBook()
        let unitIds = Set(book.units.map(\.id))
        XCTAssertEqual(course.lessons.map(\.number), Array(1...course.lessons.count))
        XCTAssertEqual(Set(course.lessons.map(\.id)).count, course.lessons.count)
        for lesson in course.lessons {
            XCTAssertTrue(unitIds.contains(lesson.unitId), lesson.id)
            XCTAssertFalse(lesson.grammar.isEmpty, lesson.id)
            XCTAssertGreaterThanOrEqual(lesson.dialogue.lines.count, 3, lesson.id)
            for point in lesson.grammar {
                XCTAssertFalse(point.explanationUz.isEmpty, point.id)
                XCTAssertGreaterThanOrEqual(point.examples.count, 2, point.id)
            }
        }
    }

    func testQuizBuilderMakesValidQuestions() throws {
        let course = try loadCourse()
        let book = try ContentTests.loadBook()
        let bank = try ContentTests.loadBank()
        for lesson in course.lessons {
            let unit = try XCTUnwrap(book.units.first { $0.id == lesson.unitId })
            let quiz = LessonQuizBuilder.build(lesson: lesson, unit: unit, bank: bank)
            XCTAssertGreaterThanOrEqual(quiz.count, LessonQuizBuilder.vocabularyQuestionCount, lesson.id)
            XCTAssertEqual(Set(quiz.map(\.id)).count, quiz.count, lesson.id)
            XCTAssertEqual(ContentValidator.validate(QuestionBank(version: 1, questions: quiz)), [], lesson.id)
        }
    }

    func testStarsAndUnlocking() throws {
        XCTAssertEqual(LessonScoring.stars(correct: 10, total: 10), 3)
        XCTAssertEqual(LessonScoring.stars(correct: 9, total: 10), 2)
        XCTAssertEqual(LessonScoring.stars(correct: 7, total: 10), 1)
        XCTAssertEqual(LessonScoring.stars(correct: 6, total: 10), 0)

        let course = try loadCourse()
        let first = course.lessons[0], second = course.lessons[1]
        XCTAssertTrue(LessonScoring.isUnlocked(first, starsByLessonId: [:], in: course))
        XCTAssertFalse(LessonScoring.isUnlocked(second, starsByLessonId: [:], in: course))
        XCTAssertTrue(LessonScoring.isUnlocked(second, starsByLessonId: [first.id: 1], in: course))
    }
}

final class GamificationTests: XCTestCase {
    func testLevels() {
        XCTAssertEqual(PlayerLevel.forXP(0).level, 1)
        XCTAssertEqual(PlayerLevel.forXP(99).level, 1)
        XCTAssertEqual(PlayerLevel.forXP(100).level, 2)
        XCTAssertEqual(PlayerLevel.forXP(175).progress, 0.5, accuracy: 1e-9)
        let top = PlayerLevel.forXP(10_000)
        XCTAssertEqual(top.level, PlayerLevel.thresholds.count)
        XCTAssertNil(top.nextLevelXP)
        XCTAssertEqual(top.progress, 1)
        XCTAssertEqual(PlayerLevel.titles.count, PlayerLevel.thresholds.count)
    }

    func testAchievements() {
        XCTAssertTrue(Achievements.unlocked(for: .init()).isEmpty)
        let unlocked = Achievements.unlocked(for: .init(longestStreak: 7, learnedWords: 60, completedLessons: 1, bestMockScore: 62))
        XCTAssertEqual(unlocked, ["streak3", "streak7", "words50", "lesson1", "mock60"])
        XCTAssertEqual(Set(Achievements.all.map(\.0.id)).count, Achievements.all.count)
    }

    func testWeakTopics() {
        let answers = [
            ("u01", true), ("u01", true), ("u01", true),
            ("u02", false), ("u02", true), ("u02", false),
            ("u03", false), ("u03", true), ("u03", true),
            ("u04", false),
        ].map { WeakTopicAnalyzer.Answer(unitId: $0.0, isCorrect: $0.1) }
        let weak = WeakTopicAnalyzer.weakest(answers)
        XCTAssertEqual(weak.map(\.unitId), ["u02", "u03"])
    }

    func testScoreRange() {
        XCTAssertEqual(ScoreEstimator.range(for: 53), 50...60)
        XCTAssertEqual(ScoreEstimator.range(for: 100), 90...100)
        XCTAssertEqual(ScoreEstimator.range(for: 4), 0...10)
    }

    func testXPRules() {
        XCTAssertGreaterThan(XPRules.lessonCompleted(stars: 3), XPRules.lessonCompleted(stars: 1))
        XCTAssertGreaterThan(XPRules.answer(correct: true), XPRules.answer(correct: false))
    }
}
