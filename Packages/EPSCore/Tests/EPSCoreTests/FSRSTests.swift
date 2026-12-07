import XCTest
@testable import EPSCore

final class FSRSTests: XCTestCase {
    let scheduler = FSRSScheduler()
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    let day: TimeInterval = 86_400

    func testRetrievabilityIsNinetyPercentAtStability() {
        XCTAssertEqual(scheduler.forgettingCurve(elapsedDays: 10, stability: 10), 0.9, accuracy: 1e-9)
        XCTAssertEqual(scheduler.forgettingCurve(elapsedDays: 0, stability: 10), 1, accuracy: 1e-9)
    }

    func testIntervalEqualsStabilityAtDefaultRetention() {
        XCTAssertEqual(scheduler.nextIntervalDays(stability: 10), 10)
        XCTAssertEqual(scheduler.nextIntervalDays(stability: 0.2), 1, "minimal interval 1 kun")
    }

    func testNewCardLearningSteps() {
        let card = CardMemory.new(at: start)

        let again = scheduler.review(card, rating: .again, at: start)
        XCTAssertEqual(again.phase, .learning)
        XCTAssertEqual(again.due, start.addingTimeInterval(60))

        let good = scheduler.review(card, rating: .good, at: start)
        XCTAssertEqual(good.phase, .learning)
        XCTAssertEqual(good.step, 1)
        XCTAssertEqual(good.due, start.addingTimeInterval(600))

        let easy = scheduler.review(card, rating: .easy, at: start)
        XCTAssertEqual(easy.phase, .review)
        XCTAssertGreaterThanOrEqual(easy.due.timeIntervalSince(start), 10 * day)
        XCTAssertEqual(easy.reps, 1)
        XCTAssertEqual(easy.lastReview, start)
    }

    func testGraduatesAfterLastLearningStep() {
        var card = scheduler.review(.new(at: start), rating: .good, at: start)
        let later = start.addingTimeInterval(600)
        card = scheduler.review(card, rating: .good, at: later)
        XCTAssertEqual(card.phase, .review)
        XCTAssertGreaterThanOrEqual(card.due.timeIntervalSince(later), day)
    }

    func testInitialValuesAreOrderedByRating() {
        let s = Rating.allCases.map(scheduler.initialStability)
        XCTAssertEqual(s, s.sorted())
        let d = Rating.allCases.map { scheduler.initialDifficulty($0) }
        XCTAssertEqual(d, d.sorted(by: >), "yaxshiroq baho = osonroq kartochka")
        XCTAssertTrue(d.allSatisfy { (1...10).contains($0) })
    }

    func testReviewIntervalsGrowWithBetterRatings() {
        let card = reviewCard(stability: 5, difficulty: 5, lastReview: start)
        let now = start.addingTimeInterval(5 * day)
        let preview = scheduler.preview(card, at: now)
        let hard = preview[.hard]!, good = preview[.good]!, easy = preview[.easy]!
        XCTAssertLessThan(preview[.again]!, hard)
        XCTAssertLessThan(hard, good)
        XCTAssertLessThan(good, easy)
    }

    func testSuccessfulReviewIncreasesStability() {
        let card = reviewCard(stability: 5, difficulty: 5, lastReview: start)
        let next = scheduler.review(card, rating: .good, at: start.addingTimeInterval(5 * day))
        XCTAssertGreaterThan(next.stability, 5)
        XCTAssertEqual(next.phase, .review)
    }

    func testLapseMovesToRelearningAndLowersStability() {
        let card = reviewCard(stability: 20, difficulty: 5, lastReview: start)
        let now = start.addingTimeInterval(20 * day)
        let next = scheduler.review(card, rating: .again, at: now)
        XCTAssertEqual(next.phase, .relearning)
        XCTAssertEqual(next.lapses, 1)
        XCTAssertLessThan(next.stability, 20)
        XCTAssertGreaterThan(next.difficulty, 5)
        XCTAssertEqual(next.due, now.addingTimeInterval(600))

        let relearned = scheduler.review(next, rating: .good, at: now.addingTimeInterval(600))
        XCTAssertEqual(relearned.phase, .review)
    }

    func testDifficultyStaysInBounds() {
        var card = scheduler.review(.new(at: start), rating: .again, at: start)
        var now = start
        for _ in 0..<30 {
            now = card.due
            card = scheduler.review(card, rating: .again, at: now)
        }
        XCTAssertLessThanOrEqual(card.difficulty, 10)
        for _ in 0..<30 {
            now = card.due
            card = scheduler.review(card, rating: .easy, at: now)
        }
        XCTAssertGreaterThanOrEqual(card.difficulty, 1)
        XCTAssertLessThanOrEqual(scheduler.nextIntervalDays(stability: card.stability), 36_500)
    }

    func testRetrievabilityDecreasesOverTime() {
        let card = reviewCard(stability: 10, difficulty: 5, lastReview: start)
        let r1 = scheduler.retrievability(of: card, at: start.addingTimeInterval(1 * day))
        let r2 = scheduler.retrievability(of: card, at: start.addingTimeInterval(30 * day))
        XCTAssertGreaterThan(r1, r2)
        XCTAssertEqual(scheduler.retrievability(of: .new(at: start), at: start), 0)
    }

    func testMemoryIsCodable() throws {
        let card = scheduler.review(.new(at: start), rating: .good, at: start)
        let data = try JSONEncoder().encode(card)
        XCTAssertEqual(try JSONDecoder().decode(CardMemory.self, from: data), card)
    }

    private func reviewCard(stability: Double, difficulty: Double, lastReview: Date) -> CardMemory {
        CardMemory(
            phase: .review,
            stability: stability,
            difficulty: difficulty,
            due: lastReview.addingTimeInterval(stability * day),
            lastReview: lastReview,
            reps: 3
        )
    }
}
