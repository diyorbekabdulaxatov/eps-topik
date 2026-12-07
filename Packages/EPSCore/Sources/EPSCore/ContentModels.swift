import Foundation

// MARK: - Lug'at

/// `Content/vocabulary.json` fayli. Platformaga bog'liq emas: Android ilova ham shu faylni o'qiydi.
public struct VocabularyBook: Codable, Hashable, Sendable {
    public var version: Int
    public var attribution: String?
    public var units: [VocabularyUnit]

    public init(version: Int, attribution: String? = nil, units: [VocabularyUnit]) {
        self.version = version
        self.attribution = attribution
        self.units = units
    }

    public var allWords: [Word] { units.flatMap(\.words) }
}

public struct VocabularyUnit: Codable, Hashable, Identifiable, Sendable {
    /// Barqaror ID, masalan `u01`. Foydalanuvchi progressi shu ID'larga bog'lanadi.
    public var id: String
    public var number: Int
    public var titleKo: String
    public var titleUz: String
    /// SF Symbol nomi.
    public var symbol: String
    public var words: [Word]

    public init(id: String, number: Int, titleKo: String, titleUz: String, symbol: String, words: [Word]) {
        self.id = id
        self.number = number
        self.titleKo = titleKo
        self.titleUz = titleUz
        self.symbol = symbol
        self.words = words
    }
}

public struct Word: Codable, Hashable, Identifiable, Sendable {
    /// Barqaror ID, masalan `v1.u01.w001`.
    public var id: String
    public var ko: String
    public var uz: String
    /// So'z turkumi: `ot`, `fe'l`, `sifat`, `ibora`, `son`, `olmosh`, `ravish`.
    public var pos: String?
    public var example: Example?

    public init(id: String, ko: String, uz: String, pos: String? = nil, example: Example? = nil) {
        self.id = id
        self.ko = ko
        self.uz = uz
        self.pos = pos
        self.example = example
    }
}

public struct Example: Codable, Hashable, Sendable {
    public var ko: String
    public var uz: String

    public init(ko: String, uz: String) {
        self.ko = ko
        self.uz = uz
    }
}

// MARK: - Savollar

/// `Content/questions.json` fayli.
public struct QuestionBank: Codable, Hashable, Sendable {
    public var version: Int
    public var questions: [Question]

    public init(version: Int, questions: [Question]) {
        self.version = version
        self.questions = questions
    }

    public func questions(in section: ExamSection) -> [Question] {
        questions.filter { $0.section == section }
    }
}

public enum ExamSection: String, Codable, CaseIterable, Hashable, Sendable {
    case reading
    case listening

    public var titleKo: String {
        switch self {
        case .reading: "읽기"
        case .listening: "듣기"
        }
    }

    public var titleUz: String {
        switch self {
        case .reading: "O'qish"
        case .listening: "Tinglash"
        }
    }
}

public struct Question: Codable, Hashable, Identifiable, Sendable {
    /// Barqaror ID, masalan `v1.r.001`.
    public var id: String
    public var section: ExamSection
    /// Savol turi (`picture-word`, `grammar-blank`, `sign`, `passage`, `dialogue`, ...). Statistika uchun.
    public var type: String
    public var unitId: String?
    public var instruction: Instruction
    /// O'qish matni (e'lon, jadval, dialog). Koreys tilida.
    public var passage: String?
    /// Rasm o'rnida SF Symbol nomi.
    public var image: String?
    /// Tinglash matni: qurilmada koreyscha nutq sintezi bilan o'qiladi.
    public var script: [ScriptLine]?
    /// Asosiy savol matni (masalan, "여자는 어디에 갑니까?").
    public var stem: String?
    public var choices: [Choice]
    /// To'g'ri javob indeksi (0 dan).
    public var answer: Int
    /// O'zbekcha tushuntirish.
    public var explanation: String

    public init(
        id: String,
        section: ExamSection,
        type: String,
        unitId: String? = nil,
        instruction: Instruction,
        passage: String? = nil,
        image: String? = nil,
        script: [ScriptLine]? = nil,
        stem: String? = nil,
        choices: [Choice],
        answer: Int,
        explanation: String
    ) {
        self.id = id
        self.section = section
        self.type = type
        self.unitId = unitId
        self.instruction = instruction
        self.passage = passage
        self.image = image
        self.script = script
        self.stem = stem
        self.choices = choices
        self.answer = answer
        self.explanation = explanation
    }

    public func isCorrect(_ choiceIndex: Int?) -> Bool {
        choiceIndex == answer
    }

    /// Tinglash matnini bitta satrga yig'adi (masalan, javobdan keyin ko'rsatish uchun).
    public var transcript: String? {
        guard let script, !script.isEmpty else { return nil }
        return script.map { line in
            switch line.speaker {
            case .narrator: return line.text
            case .man: return "남: \(line.text)"
            case .woman: return "여: \(line.text)"
            }
        }.joined(separator: "\n")
    }
}

public struct Instruction: Codable, Hashable, Sendable {
    public var ko: String
    public var uz: String

    public init(ko: String, uz: String) {
        self.ko = ko
        self.uz = uz
    }
}

public struct ScriptLine: Codable, Hashable, Sendable {
    public enum Speaker: String, Codable, Hashable, Sendable {
        case narrator
        case man
        case woman
    }

    public var speaker: Speaker
    public var text: String

    public init(speaker: Speaker, text: String) {
        self.speaker = speaker
        self.text = text
    }
}

/// Javob varianti: matn yoki rasm (SF Symbol).
public struct Choice: Codable, Hashable, Sendable {
    public var text: String?
    public var image: String?

    public init(text: String? = nil, image: String? = nil) {
        self.text = text
        self.image = image
    }
}
