import EPSCore
import SwiftUI

struct ExamResultView: View {
    let record: ExamRecord
    let questions: [Question]
    var onClose: (() -> Void)?

    @State private var reviewing: ReviewItem?
    @State private var showPaywall = false
    @Environment(ContentStore.self) private var content
    @Environment(EntitlementStore.self) private var entitlements
    @AppStorage(SettingsKey.sector) private var sectorRaw = SettingsDefault.sector

    private struct ReviewItem: Identifiable {
        let id: String
        let number: Int
        let question: Question
    }

    private var answers: [String: Int] { record.sheet?.answers ?? [:] }

    var body: some View {
        List {
            Section {
                scoreHeader
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section("Bo'limlar") {
                sectionRow(.reading, correct: record.readingCorrect, total: record.readingTotal)
                sectionRow(.listening, correct: record.listeningCorrect, total: record.listeningTotal)
                LabeledContent("Sarflangan vaqt", value: Duration.seconds(record.durationSeconds).formatted(.time(pattern: .minuteSecond)))
            }

            if !weakTopics.isEmpty {
                Section {
                    if entitlements.isPremium {
                        ForEach(weakTopics, id: \.unitId) { topic in
                            LabeledContent(content.unit(id: topic.unitId)?.titleUz ?? topic.unitId) {
                                Text("\(topic.correct)/\(topic.total)")
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.wrong)
                            }
                        }
                    } else {
                        Button {
                            showPaywall = true
                        } label: {
                            Label("\(weakTopics.count) ta zaif mavzu aniqlandi. Ko'rish uchun Premium", systemImage: "lock.fill")
                                .foregroundStyle(.orange)
                        }
                    }
                } header: {
                    Text("Zaif mavzular")
                } footer: {
                    Text("Shu mavzularni Darslar va Mashq bo'limida qayta ishlang.")
                }
            }

            Section {
                ForEach(Array(questions.enumerated()), id: \.element.id) { offset, question in
                    let chosen = answers[question.id]
                    Button {
                        reviewing = ReviewItem(id: question.id, number: offset + 1, question: question)
                    } label: {
                        HStack {
                            Image(systemName: question.isCorrect(chosen) ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundStyle(question.isCorrect(chosen) ? Theme.correct : Theme.wrong)
                            Text("\(offset + 1).")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                            Text(question.stem ?? question.instruction.ko)
                                .lineLimit(1)
                                .foregroundStyle(.primary)
                            Spacer()
                            Text(chosen.map { ChoiceMarker.symbol($0) } ?? "—")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                Text("Javoblar")
            } footer: {
                Text("Xato javoblar \"Xatolar daftari\"ga qo'shildi.")
            }
        }
        .navigationTitle("Natija")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let onClose {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Yopish", action: onClose)
                }
            }
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView(reason: "Zaif mavzular tahlili va cheksiz mock imtihonlar Premium'da.")
        }
        .sheet(item: $reviewing) { item in
            NavigationStack {
                ScrollView {
                    QuestionContentView(
                        question: item.question,
                        number: item.number,
                        selection: .constant(answers[item.question.id]),
                        reveal: true,
                        isLocked: true
                    )
                    .padding()
                }
                .background(Color(.systemGroupedBackground))
                .navigationTitle("\(item.number)-savol")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Yopish") { reviewing = nil }
                    }
                }
            }
        }
    }

    private var weakTopics: [WeakTopicAnalyzer.Topic] {
        let items = questions.compactMap { question -> WeakTopicAnalyzer.Answer? in
            guard let unitId = question.unitId else { return nil }
            return WeakTopicAnalyzer.Answer(unitId: unitId, isCorrect: question.isCorrect(answers[question.id]))
        }
        return WeakTopicAnalyzer.weakest(items, minimumAnswers: 2)
    }

    private var scoreHeader: some View {
        let score = record.scaledTo100
        return VStack(spacing: 10) {
            Text("Ballingiz")
                .font(.headline)
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(score.scoreText)
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                Text("/ 100")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
            Text(verdict(score))
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
    }

    private func sectionRow(_ section: ExamSection, correct: Int, total: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(section.titleUz) (\(section.titleKo))").font(.headline)
                Spacer()
                Text("\(correct)/\(total)").monospacedDigit()
            }
            ProgressView(value: Double(correct), total: Double(max(total, 1)))
                .tint(section == .reading ? Theme.reading : Theme.listening)
        }
        .padding(.vertical, 4)
    }

    /// Minimal chegara soha bo'yicha (ishlab chiqarish ~60, boshqalar ~45). Undan yuqorilar
    /// ball bo'yicha saralanadi, shuning uchun maqsad iloji boricha yuqori ball.
    private func verdict(_ score: Double) -> String {
        let sector = EPSSector(rawValue: sectorRaw) ?? .manufacturing
        let minimum = Double(sector.minimumScore)
        if score >= 80 {
            return "A'lo! Raqobatbardosh natija."
        } else if score >= minimum {
            return "\(sector.titleUz) sohasi uchun minimal chegaradan (≈\(sector.minimumScore)) o'tdingiz. Ballni yanada oshiring!"
        } else {
            return "\(sector.titleUz) uchun ≈\(sector.minimumScore) ball kerak. Lug'at va mashqlarni davom ettiring."
        }
    }
}
