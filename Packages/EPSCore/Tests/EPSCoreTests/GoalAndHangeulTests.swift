import XCTest
@testable import EPSCore

final class StudyGoalTests: XCTestCase {
    func testDaysUntil() {
        let calendar = Calendar(identifier: .gregorian)
        let now = calendar.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 22))!
        let exam = calendar.date(from: DateComponents(year: 2027, month: 1, day: 31, hour: 8))!
        XCTAssertEqual(StudyGoal.daysUntil(exam, from: now, calendar: calendar), 30)
        XCTAssertEqual(StudyGoal.daysUntil(now, from: exam, calendar: calendar), 0)
    }

    func testRecommendedPace() {
        XCTAssertEqual(StudyGoal.recommendedNewWordsPerDay(remainingWords: 120, daysLeft: 100), 5)
        XCTAssertEqual(StudyGoal.recommendedNewWordsPerDay(remainingWords: 1_000, daysLeft: 114), 10)
        XCTAssertEqual(StudyGoal.recommendedNewWordsPerDay(remainingWords: 2_000, daysLeft: 20), 30, "yuqori chegara")
        XCTAssertEqual(StudyGoal.recommendedNewWordsPerDay(remainingWords: 0, daysLeft: 20), 5)
    }

    func testSectorThresholds() {
        XCTAssertEqual(EPSSector.manufacturing.minimumScore, 60)
        XCTAssertEqual(EPSSector.service.minimumScore, 45)
    }
}

final class AccessPolicyTests: XCTestCase {
    let policy = AccessPolicy.standard

    func testUnits() {
        XCTAssertFalse(policy.isUnitLocked(number: 3, isPremium: false))
        XCTAssertTrue(policy.isUnitLocked(number: 4, isPremium: false))
        XCTAssertFalse(policy.isUnitLocked(number: 4, isPremium: true))
        XCTAssertTrue(policy.isLessonLocked(number: 4, isPremium: false))
        XCTAssertFalse(policy.isLessonLocked(number: 3, isPremium: false))
    }

    func testDailyQuestions() {
        XCTAssertEqual(policy.remainingQuestions(answeredToday: 5, isPremium: false), 15)
        XCTAssertEqual(policy.remainingQuestions(answeredToday: 25, isPremium: false), 0)
        XCTAssertNil(policy.remainingQuestions(answeredToday: 25, isPremium: true))
    }

    func testMockExams() {
        XCTAssertTrue(policy.canStartMockExam(examsTaken: 0, isPremium: false))
        XCTAssertFalse(policy.canStartMockExam(examsTaken: 1, isPremium: false))
        XCTAssertTrue(policy.canStartMockExam(examsTaken: 9, isPremium: true))
    }
}

final class HangeulTests: XCTestCase {
    func testCourseFileIsValid() throws {
        let url = ContentTests.contentDirectory.appendingPathComponent("hangeul.json")
        let course = try JSONDecoder().decode(HangeulCourse.self, from: Data(contentsOf: url))
        XCTAssertGreaterThanOrEqual(course.lessons.count, 6)
        XCTAssertEqual(Set(course.lessons.map(\.id)).count, course.lessons.count)
        XCTAssertEqual(course.lessons.map(\.number), Array(1...course.lessons.count))
        let symbols = course.allLetters.map(\.symbol)
        XCTAssertEqual(Set(symbols).count, symbols.count, "harflar takrorlanmasin")
        for letter in course.allLetters {
            XCTAssertFalse(letter.sound.isEmpty, letter.symbol)
            XCTAssertFalse(letter.romanization.isEmpty, letter.symbol)
            XCTAssertFalse(letter.noteUz.isEmpty, letter.symbol)
        }
    }

    func testQuizHasValidAnswersAndDistinctOptions() throws {
        let url = ContentTests.contentDirectory.appendingPathComponent("hangeul.json")
        let course = try JSONDecoder().decode(HangeulCourse.self, from: Data(contentsOf: url))
        var pool: [HangeulLetter] = []
        for lesson in course.lessons {
            pool += lesson.letters
            let items = HangeulQuizBuilder.build(lesson: lesson, pool: pool)
            XCTAssertEqual(items.count, lesson.letters.count * 2, lesson.id)
            for item in items {
                XCTAssertEqual(item.options[item.answer], item.letter)
                XCTAssertEqual(Set(item.options.map(\.romanization)).count, item.options.count, "\(lesson.id) \(item.letter.symbol)")
                XCTAssertGreaterThanOrEqual(item.options.count, 3, "\(lesson.id) \(item.letter.symbol)")
            }
        }
    }
}
