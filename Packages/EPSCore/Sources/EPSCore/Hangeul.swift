import Foundation

/// `Content/hangeul.json`: koreys alifbosi kursi.
public struct HangeulCourse: Codable, Hashable, Sendable {
    public var version: Int
    public var lessons: [HangeulLesson]

    public init(version: Int, lessons: [HangeulLesson]) {
        self.version = version
        self.lessons = lessons
    }

    public var allLetters: [HangeulLetter] { lessons.flatMap(\.letters) }
}

public struct HangeulLesson: Codable, Hashable, Identifiable, Sendable {
    public var id: String
    public var number: Int
    public var titleUz: String
    public var summaryUz: String
    /// Darsdan oldin o'qiladigan qisqa tushuntirish.
    public var tipUz: String
    public var letters: [HangeulLetter]

    public init(id: String, number: Int, titleUz: String, summaryUz: String, tipUz: String, letters: [HangeulLetter]) {
        self.id = id
        self.number = number
        self.titleUz = titleUz
        self.summaryUz = summaryUz
        self.tipUz = tipUz
        self.letters = letters
    }
}

public struct HangeulLetter: Codable, Hashable, Identifiable, Sendable {
    /// Harf (masalan `ㄱ`) yoki bo'g'in (`각`).
    public var symbol: String
    /// Lotin yozuvida o'qilishi (masalan `g/k`).
    public var romanization: String
    /// Nutq sintezi o'qiydigan bo'g'in (yakka harfni TTS yaxshi o'qimaydi), masalan `가`.
    public var sound: String
    /// O'zbekcha talaffuz izohi.
    public var noteUz: String
    public var example: Example?

    public var id: String { symbol }

    public init(symbol: String, romanization: String, sound: String, noteUz: String, example: Example? = nil) {
        self.symbol = symbol
        self.romanization = romanization
        self.sound = sound
        self.noteUz = noteUz
        self.example = example
    }
}

/// Hangeul darsi uchun mashq savollarini yaratadi.
public enum HangeulQuizBuilder {
    public enum Kind: String, Hashable, Sendable {
        /// Tovushni eshitib, harfni tanlash.
        case listenPickLetter
        /// Harfni ko'rib, o'qilishini tanlash.
        case letterPickRomanization
    }

    public struct Item: Hashable, Identifiable, Sendable {
        public var id: String { "\(kind.rawValue).\(letter.symbol)" }
        public var kind: Kind
        public var letter: HangeulLetter
        public var options: [HangeulLetter]
        public var answer: Int
    }

    /// - Parameters:
    ///   - lesson: joriy dars (savollar shu darsning harflaridan).
    ///   - pool: noto'g'ri variantlar uchun harflar (joriy va oldingi darslar).
    public static func build<G: RandomNumberGenerator>(
        lesson: HangeulLesson,
        pool: [HangeulLetter],
        using generator: inout G
    ) -> [Item] {
        var items: [Item] = []
        let candidates = uniqueByRomanization(pool + lesson.letters)
        for letter in lesson.letters {
            for kind in [Kind.listenPickLetter, .letterPickRomanization] {
                let distractors = candidates
                    .filter { $0.symbol != letter.symbol && $0.romanization != letter.romanization }
                    .shuffled(using: &generator)
                    .prefix(3)
                var options = Array(distractors) + [letter]
                options.shuffle(using: &generator)
                guard let answer = options.firstIndex(of: letter), options.count >= 2 else { continue }
                items.append(Item(kind: kind, letter: letter, options: options, answer: answer))
            }
        }
        return items.shuffled(using: &generator)
    }

    public static func build(lesson: HangeulLesson, pool: [HangeulLetter]) -> [Item] {
        var generator = SystemRandomNumberGenerator()
        return build(lesson: lesson, pool: pool, using: &generator)
    }

    private static func uniqueByRomanization(_ letters: [HangeulLetter]) -> [HangeulLetter] {
        var seenSymbols = Set<String>()
        var seenRomanization = Set<String>()
        return letters.filter { letter in
            guard !seenSymbols.contains(letter.symbol), !seenRomanization.contains(letter.romanization) else { return false }
            seenSymbols.insert(letter.symbol)
            seenRomanization.insert(letter.romanization)
            return true
        }
    }
}
