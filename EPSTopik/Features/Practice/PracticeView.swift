import EPSCore
import SwiftData
import SwiftUI

struct PracticeView: View {
    @Environment(ContentStore.self) private var content
    @Environment(EntitlementStore.self) private var entitlements
    @Query private var cards: [StudyCard]
    @Query(sort: \QuestionAttempt.date, order: .reverse) private var attempts: [QuestionAttempt]
    @State private var activeSet: PracticeSet?
    @State private var paywallReason: String?

    private static let sessionSize = 10

    var body: some View {
        NavigationStack {
            List {
                if let remaining = remainingToday {
                    Section {
                        HStack {
                            Label("Bugun bepul: \(remaining) / \(AccessPolicy.standard.freeQuestionsPerDay) savol qoldi", systemImage: "gift.fill")
                                .font(.subheadline)
                            Spacer()
                            Button("Premium") { showPaywall(nil) }
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }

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
                        start(title: "Xatolar daftari", questions: mistakes.compactMap(content.question), mode: .mistakes, shuffle: false)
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
            .sheet(isPresented: $isPaywallPresented) {
                PaywallView(reason: paywallReason)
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

    @State private var isPaywallPresented = false

    private func showPaywall(_ reason: String?) {
        paywallReason = reason
        isPaywallPresented = true
    }

    /// Bepul qatlamda bugun qolgan savollar; Premium uchun `nil`.
    private var remainingToday: Int? {
        let startOfDay = Calendar.current.startOfDay(for: .now)
        let answeredToday = attempts
            .prefix { $0.date >= startOfDay }
            .filter { $0.modeRaw == AttemptMode.practice.rawValue || $0.modeRaw == AttemptMode.mistakes.rawValue }
            .count
        return AccessPolicy.standard.remainingQuestions(answeredToday: answeredToday, isPremium: entitlements.isPremium)
    }

    private func start(title: String, questions: [Question], mode: AttemptMode = .practice, shuffle: Bool = true) {
        var limit = Self.sessionSize
        if let remaining = remainingToday {
            guard remaining > 0 else {
                showPaywall("Bugungi \(AccessPolicy.standard.freeQuestionsPerDay) ta bepul savol tugadi. Ertaga davom eting yoki Premium'ga o'ting.")
                return
            }
            limit = min(limit, remaining)
        }
        let ordered = shuffle ? questions.shuffled() : questions
        let picked = Array(ordered.prefix(limit))
        guard !picked.isEmpty else { return }
        activeSet = PracticeSet(title: title, questions: picked, mode: mode)
    }
}

#Preview {
    PracticeView()
        .environment(ContentStore())
        .environment(SpeechService())
        .environment(EntitlementStore())
        .modelContainer(PreviewData.container)
}
