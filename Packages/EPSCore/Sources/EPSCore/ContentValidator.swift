import Foundation

public enum ContentLoader {
    public static func decodeVocabulary(from data: Data) throws -> VocabularyBook {
        try JSONDecoder().decode(VocabularyBook.self, from: data)
    }

    public static func decodeQuestions(from data: Data) throws -> QuestionBank {
        try JSONDecoder().decode(QuestionBank.self, from: data)
    }
}

/// Kontent fayllarini tekshiradi: ID'lar takrorlanmasin, javob indeksi to'g'ri bo'lsin va hokazo.
/// Testlarda va (keyinchalik) kontent import skriptida ishlatiladi.
public enum ContentValidator {
    public static func validate(_ book: VocabularyBook) -> [String] {
        var issues: [String] = []
        var unitIds = Set<String>()
        var wordIds = Set<String>()
        for unit in book.units {
            if !unitIds.insert(unit.id).inserted {
                issues.append("Bo'lim ID takrorlangan: \(unit.id)")
            }
            if unit.words.isEmpty {
                issues.append("Bo'limda so'z yo'q: \(unit.id)")
            }
            for word in unit.words {
                if !wordIds.insert(word.id).inserted {
                    issues.append("So'z ID takrorlangan: \(word.id)")
                }
                if !word.id.hasPrefix("v1.\(unit.id).") {
                    issues.append("So'z ID bo'limga mos emas: \(word.id)")
                }
                if word.ko.trimmed.isEmpty || word.uz.trimmed.isEmpty {
                    issues.append("Bo'sh tarjima: \(word.id)")
                }
                if let example = word.example, example.ko.trimmed.isEmpty || example.uz.trimmed.isEmpty {
                    issues.append("Bo'sh misol: \(word.id)")
                }
            }
        }
        return issues
    }

    public static func validate(_ bank: QuestionBank, unitIds: Set<String> = []) -> [String] {
        var issues: [String] = []
        var ids = Set<String>()
        for question in bank.questions {
            let id = question.id
            if !ids.insert(id).inserted {
                issues.append("Savol ID takrorlangan: \(id)")
            }
            if question.choices.count != 4 {
                issues.append("\(id): 4 ta variant bo'lishi kerak, \(question.choices.count) ta bor")
            }
            if !question.choices.indices.contains(question.answer) {
                issues.append("\(id): javob indeksi noto'g'ri (\(question.answer))")
            }
            for (index, choice) in question.choices.enumerated() {
                let hasText = !(choice.text?.trimmed.isEmpty ?? true)
                let hasImage = !(choice.image?.trimmed.isEmpty ?? true)
                if hasText == hasImage {
                    issues.append("\(id): \(index + 1)-variantda matn yoki rasmdan faqat bittasi bo'lishi kerak")
                }
            }
            let keys = question.choices.map { $0.text ?? $0.image ?? "" }
            if Set(keys).count != keys.count {
                issues.append("\(id): variantlar takrorlangan")
            }
            switch question.section {
            case .listening:
                if question.script?.isEmpty ?? true {
                    issues.append("\(id): tinglash savolida matn (script) yo'q")
                }
            case .reading:
                if question.script != nil {
                    issues.append("\(id): o'qish savolida script bo'lmasligi kerak")
                }
            }
            if question.explanation.trimmed.isEmpty {
                issues.append("\(id): tushuntirish yo'q")
            }
            if let unitId = question.unitId, !unitIds.isEmpty, !unitIds.contains(unitId) {
                issues.append("\(id): noma'lum bo'lim \(unitId)")
            }
        }
        return issues
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
