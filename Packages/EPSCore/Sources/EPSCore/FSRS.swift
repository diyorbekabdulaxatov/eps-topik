import Foundation

// FSRS-5 (Free Spaced Repetition Scheduler) algoritmi.
// Formulalar: https://github.com/open-spaced-repetition/fsrs4anki/wiki/The-Algorithm
// Sof Swift, tashqi paketlarsiz: shu fayl keyin Kotlin'ga bir xil ko'chiriladi.

/// Foydalanuvchi bahosi.
public enum Rating: Int, Codable, CaseIterable, Comparable, Sendable {
    case again = 1
    case hard = 2
    case good = 3
    case easy = 4

    public static func < (lhs: Rating, rhs: Rating) -> Bool { lhs.rawValue < rhs.rawValue }

    public var titleUz: String {
        switch self {
        case .again: "Qayta"
        case .hard: "Qiyin"
        case .good: "Yaxshi"
        case .easy: "Oson"
        }
    }
}

public enum CardPhase: Int, Codable, Sendable {
    case new = 0
    case learning = 1
    case review = 2
    case relearning = 3
}

/// Bitta kartochkaning xotira holati.
public struct CardMemory: Codable, Hashable, Sendable {
    public var phase: CardPhase
    /// O'rganish (learning/relearning) bosqichidagi qadam raqami.
    public var step: Int
    /// Barqarorlik (kunlarda): eslab qolish ehtimoli 90% ga tushadigan vaqt.
    public var stability: Double
    /// Qiyinlik, 1...10.
    public var difficulty: Double
    public var due: Date
    public var lastReview: Date?
    public var reps: Int
    public var lapses: Int

    public init(
        phase: CardPhase = .new,
        step: Int = 0,
        stability: Double = 0,
        difficulty: Double = 0,
        due: Date,
        lastReview: Date? = nil,
        reps: Int = 0,
        lapses: Int = 0
    ) {
        self.phase = phase
        self.step = step
        self.stability = stability
        self.difficulty = difficulty
        self.due = due
        self.lastReview = lastReview
        self.reps = reps
        self.lapses = lapses
    }

    public static func new(at date: Date) -> CardMemory {
        CardMemory(due: date)
    }

    public func isDue(at date: Date) -> Bool { due <= date }
}

public struct FSRSParameters: Hashable, Sendable {
    /// FSRS-5 standart vazn koeffitsiyentlari (19 ta).
    public static let defaultWeights: [Double] = [
        0.40255, 1.18385, 3.173, 15.69105, 7.1949,
        0.5345, 1.4604, 0.0046, 1.54575, 0.1192,
        1.01925, 1.9395, 0.11, 0.29605, 2.2698,
        0.2315, 2.9898, 0.51655, 0.6621,
    ]

    public var weights: [Double]
    /// Maqsadli eslab qolish ehtimoli (0.7...0.97).
    public var desiredRetention: Double
    public var learningSteps: [TimeInterval]
    public var relearningSteps: [TimeInterval]
    public var maximumIntervalDays: Int

    public init(
        weights: [Double] = FSRSParameters.defaultWeights,
        desiredRetention: Double = 0.9,
        learningSteps: [TimeInterval] = [60, 600],
        relearningSteps: [TimeInterval] = [600],
        maximumIntervalDays: Int = 36_500
    ) {
        precondition(weights.count == 19, "FSRS-5 uchun 19 ta vazn kerak")
        self.weights = weights
        self.desiredRetention = min(max(desiredRetention, 0.7), 0.97)
        self.learningSteps = learningSteps
        self.relearningSteps = relearningSteps
        self.maximumIntervalDays = maximumIntervalDays
    }
}

public struct FSRSScheduler: Sendable {
    public static let decay: Double = -0.5
    /// 0.9^(1/DECAY) - 1 = 19/81: t = S bo'lganda R = 0.9.
    public static let factor: Double = pow(0.9, 1 / decay) - 1

    public let parameters: FSRSParameters
    private var w: [Double] { parameters.weights }
    private static let day: TimeInterval = 86_400

    public init(parameters: FSRSParameters = FSRSParameters()) {
        self.parameters = parameters
    }

    // MARK: Ochiq API

    /// Kartochkani baholaydi va yangi holatni qaytaradi.
    public func review(_ card: CardMemory, rating: Rating, at now: Date) -> CardMemory {
        var next = card
        let elapsedDays = card.lastReview.map { max(0, now.timeIntervalSince($0) / Self.day) } ?? 0

        switch card.phase {
        case .new:
            next.stability = initialStability(rating)
            next.difficulty = initialDifficulty(rating)
            next.step = 0
            applyStepLogic(&next, rating: rating, steps: parameters.learningSteps, phase: .learning, now: now)

        case .learning, .relearning:
            updateMemory(&next, rating: rating, elapsedDays: elapsedDays)
            let steps = card.phase == .learning ? parameters.learningSteps : parameters.relearningSteps
            applyStepLogic(&next, rating: rating, steps: steps, phase: card.phase, now: now)

        case .review:
            updateMemory(&next, rating: rating, elapsedDays: elapsedDays)
            if rating == .again {
                next.lapses += 1
                if parameters.relearningSteps.isEmpty {
                    scheduleReview(&next, now: now)
                } else {
                    next.phase = .relearning
                    next.step = 0
                    next.due = now.addingTimeInterval(parameters.relearningSteps[0])
                }
            } else {
                scheduleReview(&next, now: now)
            }
        }

        next.reps += 1
        next.lastReview = now
        return next
    }

    /// Har bir baho uchun keyingi takrorlash sanasi (tugmalardagi "10 daq", "3 kun" yozuvlari uchun).
    public func preview(_ card: CardMemory, at now: Date) -> [Rating: Date] {
        var result: [Rating: Date] = [:]
        for rating in Rating.allCases {
            result[rating] = review(card, rating: rating, at: now).due
        }
        return result
    }

    /// Hozirgi eslab qolish ehtimoli (0...1). Yangi kartochka uchun 0.
    public func retrievability(of card: CardMemory, at now: Date) -> Double {
        guard card.phase != .new, let last = card.lastReview, card.stability > 0 else { return 0 }
        let elapsed = max(0, now.timeIntervalSince(last) / Self.day)
        return forgettingCurve(elapsedDays: elapsed, stability: card.stability)
    }

    /// Barqarorlik bo'yicha keyingi interval (kun), maqsadli ehtimolga ko'ra.
    public func nextIntervalDays(stability: Double) -> Int {
        let raw = stability / Self.factor * (pow(parameters.desiredRetention, 1 / Self.decay) - 1)
        return min(max(Int(raw.rounded()), 1), parameters.maximumIntervalDays)
    }

    // MARK: Formulalar

    func forgettingCurve(elapsedDays t: Double, stability s: Double) -> Double {
        pow(1 + Self.factor * t / s, Self.decay)
    }

    func initialStability(_ rating: Rating) -> Double {
        max(w[rating.rawValue - 1], 0.1)
    }

    func initialDifficulty(_ rating: Rating, clamped: Bool = true) -> Double {
        let d = w[4] - exp(w[5] * Double(rating.rawValue - 1)) + 1
        return clamped ? clampDifficulty(d) : d
    }

    func nextDifficulty(_ d: Double, rating: Rating) -> Double {
        let delta = -w[6] * Double(rating.rawValue - 3)
        let damped = d + delta * (10 - d) / 9
        let reverted = w[7] * initialDifficulty(.easy, clamped: false) + (1 - w[7]) * damped
        return clampDifficulty(reverted)
    }

    func shortTermStability(_ s: Double, rating: Rating) -> Double {
        s * exp(w[17] * (Double(rating.rawValue - 3) + w[18]))
    }

    func recallStability(difficulty d: Double, stability s: Double, retrievability r: Double, rating: Rating) -> Double {
        let hardPenalty = rating == .hard ? w[15] : 1
        let easyBonus = rating == .easy ? w[16] : 1
        return s * (1 + exp(w[8]) * (11 - d) * pow(s, -w[9]) * (exp((1 - r) * w[10]) - 1) * hardPenalty * easyBonus)
    }

    func forgetStability(difficulty d: Double, stability s: Double, retrievability r: Double) -> Double {
        let longTerm = w[11] * pow(d, -w[12]) * (pow(s + 1, w[13]) - 1) * exp((1 - r) * w[14])
        let shortTerm = s / exp(w[17] * w[18])
        return min(longTerm, shortTerm)
    }

    // MARK: Yordamchi

    private func clampDifficulty(_ d: Double) -> Double { min(max(d, 1), 10) }

    private func updateMemory(_ card: inout CardMemory, rating: Rating, elapsedDays: Double) {
        let s = max(card.stability, 0.01)
        if elapsedDays < 1 {
            card.stability = shortTermStability(s, rating: rating)
        } else {
            let r = forgettingCurve(elapsedDays: elapsedDays, stability: s)
            card.stability = rating == .again
                ? forgetStability(difficulty: card.difficulty, stability: s, retrievability: r)
                : recallStability(difficulty: card.difficulty, stability: s, retrievability: r, rating: rating)
        }
        card.stability = max(card.stability, 0.01)
        card.difficulty = nextDifficulty(card.difficulty, rating: rating)
    }

    private func applyStepLogic(_ card: inout CardMemory, rating: Rating, steps: [TimeInterval], phase: CardPhase, now: Date) {
        guard !steps.isEmpty else {
            scheduleReview(&card, now: now)
            return
        }
        switch rating {
        case .again:
            card.phase = phase
            card.step = 0
            card.due = now.addingTimeInterval(steps[0])
        case .hard:
            card.phase = phase
            let current = steps[min(card.step, steps.count - 1)]
            let delay: TimeInterval
            if card.step == 0 && steps.count == 1 {
                delay = current * 1.5
            } else if card.step == 0 {
                delay = (steps[0] + steps[1]) / 2
            } else {
                delay = current
            }
            card.due = now.addingTimeInterval(delay)
        case .good:
            if card.step + 1 >= steps.count {
                scheduleReview(&card, now: now)
            } else {
                card.phase = phase
                card.step += 1
                card.due = now.addingTimeInterval(steps[card.step])
            }
        case .easy:
            scheduleReview(&card, now: now)
        }
    }

    private func scheduleReview(_ card: inout CardMemory, now: Date) {
        card.phase = .review
        card.step = 0
        card.due = now.addingTimeInterval(Double(nextIntervalDays(stability: card.stability)) * Self.day)
    }
}
