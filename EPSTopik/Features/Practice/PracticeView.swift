import EPSCore
import SwiftData
import SwiftUI

struct PracticeView: View {
    @Environment(ContentStore.self) private var content
    @Query private var cards: [StudyCard]
    @State private var activeSet: PracticeSet?

    private static let sessionSize = 10

    var body: some View {
        NavigationStack {
            List {
                Section {
                    sectionRow(.reading)
                    sectionRow(.listening)
                    Button {
                        start(title: "Aralash mashq", questions: content.questionBank.questions)
                    } label: {
                        row(title: "Aralash", subtitle: "O'qish va tinglash, \(Self.sessionSize) ta savol", systemImage: "shuffle", tint: .teal)
                    }
                } header: {
                    Text("Bo'lim bo'yicha")
                }

                Section {
                    let mistakes = StudyStore.dueMistakeIds(cards: cards)
                    let total = cards.filter { $0.kind == .question }.count
                    Button {
                        let questions = mistakes.compactMap(content.question)
                        activeSet = PracticeSet(title: "Xatolar daftari", questions: questions, mode: .mistakes)
                    } label: {
                        row(
                            title: "Xatolar daftari",
                            subtitle: total == 0 ? "Hozircha xato yo'q" : "Takrorlash kerak: \(mistakes.count) · jami: \(total)",
                            systemImage: "bookmark.fill",
                            tint: .red
                        )
                    }
                    .disabled(mistakes.isEmpty)
                } footer: {
                    Text("Noto'g'ri javob bergan savollaringiz shu yerga tushadi va aqlli takrorlash (FSRS) bilan qaytariladi.")
                }

                Section("Mavzu bo'yicha") {
                    ForEach(content.units) { unit in
                        let questions = content.questions(inUnit: unit.id)
                        if !questions.isEmpty {
                            Button {
                                start(title: unit.titleUz, questions: questions)
                            } label: {
                                row(title: unit.titleUz, subtitle: "\(unit.titleKo) · \(questions.count) ta savol", systemImage: unit.symbol, tint: .accentColor)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Mashq")
            .navigationDestination(item: $activeSet) { set in
                QuizSessionView(set: set)
            }
        }
    }

    private func sectionRow(_ section: ExamSection) -> some View {
        let questions = content.questions(in: section)
        return Button {
            start(title: "\(section.titleUz) mashqi", questions: questions)
        } label: {
            row(
                title: "\(section.titleUz) (\(section.titleKo))",
                subtitle: "\(questions.count) ta savol bazada",
                systemImage: section == .reading ? "book.fill" : "headphones",
                tint: section == .reading ? Theme.reading : Theme.listening
            )
        }
    }

    private func row(title: String, subtitle: String, systemImage: String, tint: Color) -> some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(tint, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(.primary)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
    }

    private func start(title: String, questions: [Question]) {
        let picked = Array(questions.shuffled().prefix(Self.sessionSize))
        guard !picked.isEmpty else { return }
        activeSet = PracticeSet(title: title, questions: picked, mode: .practice)
    }
}

#Preview {
    PracticeView()
        .environment(ContentStore())
        .environment(SpeechService())
        .modelContainer(PreviewData.container)
}
