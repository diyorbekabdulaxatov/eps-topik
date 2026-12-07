import EPSCore
import SwiftData
import SwiftUI

/// Mashq to'plami: navigatsiya uchun qiymat turi.
struct PracticeSet: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var questions: [Question]
    var mode: AttemptMode
}

/// Mashq rejimi: har bir javobdan keyin darhol tushuntirish ko'rsatiladi.
struct QuizSessionView: View {
    let set: PracticeSet

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(SpeechService.self) private var speech

    @State private var index = 0
    @State private var selection: Int?
    @State private var revealed = false
    @State private var results: [Bool] = []

    private var isFinished: Bool { index >= set.questions.count }

    var body: some View {
        Group {
            if isFinished {
                QuizSummaryView(title: set.title, results: results) { dismiss() }
            } else {
                questionScreen(set.questions[index])
            }
        }
        .navigationTitle(set.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .onDisappear { speech.stop() }
    }

    private func questionScreen(_ question: Question) -> some View {
        VStack(spacing: 0) {
            ProgressView(value: Double(index), total: Double(max(set.questions.count, 1)))
                .padding(.horizontal)
                .padding(.top, 8)
            ScrollView {
                QuestionContentView(
                    question: question,
                    number: index + 1,
                    selection: $selection,
                    reveal: revealed,
                    isLocked: revealed
                )
                .padding()
                .id(question.id)
            }
            .scrollBounceBehavior(.basedOnSize)

            bottomBar(question)
        }
        .background(Color(.systemGroupedBackground))
        .sensoryFeedback(trigger: results.count) { _, _ in
            guard let last = results.last else { return nil }
            return last ? .success : .error
        }
    }

    private func bottomBar(_ question: Question) -> some View {
        VStack {
            if revealed {
                Button(index + 1 < set.questions.count ? "Keyingi savol" : "Natijani ko'rish") {
                    speech.stop()
                    withAnimation {
                        index += 1
                        selection = nil
                        revealed = false
                    }
                }
                .buttonStyle(.primary)
            } else {
                Button("Tekshirish") { check(question) }
                    .buttonStyle(.primary)
                    .disabled(selection == nil)
            }
        }
        .padding()
        .background(.bar)
    }

    private func check(_ question: Question) {
        StudyStore(context: context).recordAnswer(to: question, chosen: selection, mode: set.mode)
        results.append(question.isCorrect(selection))
        withAnimation { revealed = true }
    }
}

struct QuizSummaryView: View {
    let title: String
    let results: [Bool]
    var onDone: () -> Void

    private var correct: Int { results.filter { $0 }.count }
    private var ratio: Double { results.isEmpty ? 0 : Double(correct) / Double(results.count) }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            ZStack {
                Circle().stroke(Color(.systemGray5), lineWidth: 14)
                Circle()
                    .trim(from: 0, to: ratio)
                    .stroke(ratio >= 0.6 ? Theme.correct : Color.orange, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack {
                    Text("\(correct)/\(results.count)")
                        .font(.largeTitle.bold())
                        .monospacedDigit()
                    Text("to'g'ri").foregroundStyle(.secondary)
                }
            }
            .frame(width: 180, height: 180)

            Text(message)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
            if correct < results.count {
                Text("Xato javoblar \"Xatolar daftari\"ga qo'shildi va keyinroq takrorlanadi.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            Button("Tayyor", action: onDone)
                .buttonStyle(.primary)
        }
        .padding()
        .background(Color(.systemGroupedBackground))
    }

    private var message: String {
        switch ratio {
        case 0.9...: "Ajoyib natija!"
        case 0.6..<0.9: "Yaxshi! Davom eting."
        default: "Mashq qilishda davom eting, albatta o'xshaydi."
        }
    }
}
