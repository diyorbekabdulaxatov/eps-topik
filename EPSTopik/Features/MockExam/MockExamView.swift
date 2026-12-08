import EPSCore
import SwiftData
import SwiftUI

struct MockExamView: View {
    @Environment(ContentStore.self) private var content
    @Environment(EntitlementStore.self) private var entitlements
    @Query(sort: \ExamRecord.date, order: .reverse) private var records: [ExamRecord]
    @State private var session: ExamSession?
    @State private var showPaywall = false

    private let format = ExamFormat.epsTopik

    struct ExamSession: Identifiable {
        let id = UUID()
        let questions: [Question]
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    formatCard
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                Section("Qoidalar") {
                    rule("timer", "Vaqt: \(format.totalMinutes) daqiqa. Vaqt tugasa, imtihon avtomatik yakunlanadi.")
                    rule("headphones", "Tinglash audiosi faqat \(format.listeningPlayLimit) marta ijro etiladi, xuddi haqiqiy imtihondagidek.")
                    rule("arrow.left.arrow.right", "Savollar orasida erkin o'tish va javobni o'zgartirish mumkin.")
                    rule("checkmark.seal", "Natija 100 ballik shkalada. Tushuntirishlar imtihondan keyin ko'rsatiladi.")
                }

                if !records.isEmpty {
                    Section("Natijalar tarixi") {
                        ForEach(records) { record in
                            NavigationLink {
                                ExamResultView(record: record, questions: questions(of: record))
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(record.date, format: .dateTime.day().month(.wide).hour().minute())
                                        Text("O'qish \(record.readingCorrect)/\(record.readingTotal) · Tinglash \(record.listeningCorrect)/\(record.listeningTotal)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(record.scaledTo100.scoreText)
                                        .font(.title3.bold().monospacedDigit())
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Mock imtihon")
            .fullScreenCover(item: $session) { session in
                ExamSessionView(format: format, questions: session.questions)
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView(reason: "Bepul versiyada \(AccessPolicy.standard.freeMockExams) ta mock imtihon bor. Cheksiz imtihon Premium'da.")
            }
        }
    }

    private var formatCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("EPS-TOPIK sinov imtihoni")
                    .font(.title3.bold())
                Text("Haqiqiy imtihon (CBT) formatida")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 10) {
                fact("\(format.totalQuestions)", "savol")
                fact("\(format.totalMinutes)", "daqiqa")
                fact(format.maxScore.scoreText, "ball")
            }
            Button {
                if canStart {
                    session = ExamSession(questions: ExamBuilder.build(format: format, bank: content.questionBank))
                } else {
                    showPaywall = true
                }
            } label: {
                Label(canStart ? "Imtihonni boshlash" : "Premium bilan davom etish", systemImage: canStart ? "play.fill" : "lock.fill")
            }
            .buttonStyle(.primary)
            .disabled(content.questionBank.questions.isEmpty)
            if !entitlements.isPremium {
                Text(canStart ? "Bepul versiyada 1 ta mock imtihon mavjud." : "Bepul mock imtihoningizdan foydalandingiz.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .cardStyle()
    }

    private var canStart: Bool {
        AccessPolicy.standard.canStartMockExam(examsTaken: records.count, isPremium: entitlements.isPremium)
    }

    private func fact(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title2.bold()).monospacedDigit()
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func rule(_ icon: String, _ text: String) -> some View {
        Label {
            Text(text).font(.subheadline)
        } icon: {
            Image(systemName: icon).foregroundStyle(Color.accentColor)
        }
    }

    private func questions(of record: ExamRecord) -> [Question] {
        (record.sheet?.questionIds ?? []).compactMap(content.question)
    }
}

#Preview {
    MockExamView()
        .environment(ContentStore())
        .environment(SpeechService())
        .environment(EntitlementStore())
        .modelContainer(PreviewData.container)
}
