import XCTest
@testable import EPSCore

final class StudyPlannerTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testDueCardsComeFirstSortedByDueDate() {
        let ids = ["a", "b", "c", "d", "e"]
        let memories: [String: CardMemory] = [
            "a": CardMemory(phase: .review, stability: 3, difficulty: 5, due: now.addingTimeInterval(-10), lastReview: now),
            "b": CardMemory(phase: .review, stability: 3, difficulty: 5, due: now.addingTimeInterval(-100), lastReview: now),
            "c": CardMemory(phase: .review, stability: 3, difficulty: 5, due: now.addingTimeInterval(86_400), lastReview: now),
        ]
        let queue = StudyPlanner(newCardsPerDay: 1).queue(orderedIds: ids, memories: memories, now: now, introducedToday: 0)
        XCTAssertEqual(queue.dueIds, ["b", "a"])
        XCTAssertEqual(queue.newIds, ["d"])
    }

    func testNewCardLimitRespectsCardsIntroducedToday() {
        let ids = (1...20).map { "w\($0)" }
        let planner = StudyPlanner(newCardsPerDay: 10)
        XCTAssertEqual(planner.queue(orderedIds: ids, memories: [:], now: now, introducedToday: 7).newIds.count, 3)
        XCTAssertTrue(planner.queue(orderedIds: ids, memories: [:], now: now, introducedToday: 12).newIds.isEmpty)
    }

    func testLearningCardsCanBeShownSlightlyEarly() {
        let memories = ["x": CardMemory(phase: .learning, step: 1, stability: 1, difficulty: 5, due: now.addingTimeInterval(300), lastReview: now)]
        let queue = StudyPlanner(newCardsPerDay: 0).queue(orderedIds: ["x"], memories: memories, now: now, introducedToday: 0)
        XCTAssertEqual(queue.dueIds, ["x"])
    }
}

final class ExamTests: XCTestCase {
    func testEpsFormatIsHundredPointsFortyQuestionsFiftyMinutes() {
        let format = ExamFormat.epsTopik
        XCTAssertEqual(format.totalQuestions, 40)
        XCTAssertEqual(format.maxScore, 100)
        XCTAssertEqual(format.totalMinutes, 50)
    }

    func testScoring() {
        let questions = (0..<4).map { i in
            makeQuestion(id: "r\(i)", section: .reading)
        } + (0..<4).map { i in
            makeQuestion(id: "l\(i)", section: .listening)
        }
        let answers = ["r0": 0, "r1": 0, "r2": 1, "l0": 0]
        let score = ExamScorer.score(format: .epsTopik, questions: questions, answers: answers)
        XCTAssertEqual(score.section(.reading)?.correct, 2)
        XCTAssertEqual(score.section(.listening)?.correct, 1)
        XCTAssertEqual(score.points, 7.5)
        XCTAssertEqual(score.maxPoints, 20)
        XCTAssertEqual(score.scaledTo100, 37.5)
    }

    func testBuilderTakesRequestedCountPerSectionAndKeepsOrder() {
        let bank = QuestionBank(version: 1, questions:
            (0..<30).map { makeQuestion(id: String(format: "r%02d", $0), section: .reading) } +
            (0..<5).map { makeQuestion(id: "l\($0)", section: .listening) }
        )
        let exam = ExamBuilder.build(format: .epsTopik, bank: bank)
        let reading = exam.filter { $0.section == .reading }
        XCTAssertEqual(reading.count, 20)
        XCTAssertEqual(reading.map(\.id), reading.map(\.id).sorted(), "kontent tartibi saqlanadi")
        XCTAssertEqual(exam.filter { $0.section == .listening }.count, 5, "savol yetmasa, borlari olinadi")
        XCTAssertEqual(exam.first?.section, .reading)
    }

    func testStreak() {
        let calendar = Calendar(identifier: .gregorian)
        let today = calendar.date(from: DateComponents(year: 2027, month: 1, day: 10, hour: 9))!
        func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: today)! }

        XCTAssertEqual(StreakCalculator.currentStreak(activeDays: [day(0), day(-1), day(-2), day(-4)], today: today, calendar: calendar), 3)
        XCTAssertEqual(StreakCalculator.currentStreak(activeDays: [day(-1), day(-2)], today: today, calendar: calendar), 2, "bugun hali o'qilmagan")
        XCTAssertEqual(StreakCalculator.currentStreak(activeDays: [day(-2)], today: today, calendar: calendar), 0)
        XCTAssertEqual(StreakCalculator.longestStreak(activeDays: [day(0), day(-1), day(-5), day(-6), day(-7)], calendar: calendar), 3)
    }

    func testScoreEstimateNeedsEnoughAnswers() {
        let now = Date()
        var answers = (0..<10).map { ScoreEstimator.Answer(section: .reading, isCorrect: $0 < 8, date: now) }
        XCTAssertNil(ScoreEstimator.estimate(answers: answers))
        answers += (0..<10).map { ScoreEstimator.Answer(section: .listening, isCorrect: $0 < 6, date: now) }
        XCTAssertEqual(ScoreEstimator.estimate(answers: answers)!, 70, accuracy: 1e-9)
    }

    private func makeQuestion(id: String, section: ExamSection) -> Question {
        Question(
            id: id,
            section: section,
            type: "test",
            instruction: Instruction(ko: "고르십시오", uz: "Tanlang"),
            script: section == .listening ? [ScriptLine(speaker: .narrator, text: "가")] : nil,
            choices: ["가", "나", "다", "라"].map { Choice(text: $0) },
            answer: 0,
            explanation: "-"
        )
    }
}
