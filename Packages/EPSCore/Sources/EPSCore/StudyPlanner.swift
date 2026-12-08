import Foundation

/// Takrorlash navbatini tuzadi: avval muddati kelgan kartochkalar, keyin kunlik limit ichida yangi so'zlar.
public struct StudyPlanner: Sendable {
    public var newCardsPerDay: Int

    public init(newCardsPerDay: Int = 10) {
        self.newCardsPerDay = max(0, newCardsPerDay)
    }

    public struct Queue: Equatable, Sendable {
        /// Muddati kelgan, avval ko'rilgan kartochkalar (eng eski muddat birinchi).
        public var dueIds: [String]
        /// Bugun o'rganiladigan yangi kartochkalar (kontent tartibida).
        public var newIds: [String]

        public var allIds: [String] { dueIds + newIds }
        public var isEmpty: Bool { dueIds.isEmpty && newIds.isEmpty }
        public var count: Int { dueIds.count + newIds.count }
    }

    /// - Parameters:
    ///   - orderedIds: so'zlar kontent tartibida (bo'lim, keyin so'z).
    ///   - memories: mavjud holatlar (yangi so'zlar bu yerda bo'lmaydi yoki `.new` bo'ladi).
    ///   - introducedToday: bugun allaqachon boshlangan yangi so'zlar soni.
    ///   - includeLearningAhead: o'rganish bosqichidagi kartochkalarni shu oraliqda oldinroq ko'rsatish.
    public func queue(
        orderedIds: [String],
        memories: [String: CardMemory],
        now: Date,
        introducedToday: Int,
        includeLearningAhead: TimeInterval = 20 * 60
    ) -> Queue {
        var due: [(String, Date)] = []
        var fresh: [String] = []
        let remainingNew = max(0, newCardsPerDay - introducedToday)

        for id in orderedIds {
            guard let memory = memories[id], memory.phase != .new else {
                if fresh.count < remainingNew { fresh.append(id) }
                continue
            }
            let isLearning = memory.phase == .learning || memory.phase == .relearning
            let horizon = isLearning ? now.addingTimeInterval(includeLearningAhead) : now
            if memory.due <= horizon {
                due.append((id, memory.due))
            }
        }

        due.sort { $0.1 < $1.1 }
        return Queue(dueIds: due.map(\.0), newIds: fresh)
    }
}
