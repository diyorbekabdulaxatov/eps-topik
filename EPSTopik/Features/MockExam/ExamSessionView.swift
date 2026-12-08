import Combine
import EPSCore
import SwiftData
import SwiftUI

/// Haqiqiy CBT ekraniga o'xshash mock imtihon: taymer, savollar xaritasi, audio cheklangan marta.
struct ExamSessionView: View {
    let format: ExamFormat
    let questions: [Question]

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(SpeechService.self) private var speech

    @State private var startedAt = Date()
    @State private var now = Date()
    @State private var index = 0
    @State private var answers: [String: Int] = [:]
    @State private var plays: [String: Int] = [:]
    @State private var showMap = false
    @State private var confirmSubmit = false
    @State private var confirmQuit = false
    @State private var result: ExamRecord?

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var remaining: TimeInterval {
        max(0, Double(format.totalMinutes * 60) - now.timeIntervalSince(startedAt))
    }

    private var unansweredCount: Int { questions.filter { answers[$0.id] == nil }.count }

    var body: some View {
        NavigationStack {
            Group {
                if let result {
                    ExamResultView(record: result, questions: questions, onClose: { dismiss() })
                } else if questions.isEmpty {
                    ContentUnavailableView("Savollar yo'q", systemImage: "tray")
                } else {
                    examScreen
                }
            }
            .interactiveDismissDisabled(result == nil)
        }
        .onReceive(ticker) { date in
            guard result == nil else { return }
            now = date
            if remaining <= 0 { submit() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { now = Date() }
        }
        .onDisappear { speech.stop() }
    }

    private var examScreen: some View {
        let question = questions[index]
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("\(question.section.titleKo) · \(question.section.titleUz)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(question.section == .reading ? Theme.reading : Theme.listening)
                    QuestionContentView(
                        question: question,
                        number: index + 1,
                        selection: answerBinding(for: question),
                        playsRemaining: question.script == nil ? nil : max(0, format.listeningPlayLimit - (plays[question.id] ?? 0)),
                        onPlay: { plays[question.id, default: 0] += 1 }
                    )
                }
                .padding()
                .id(question.id)
            }
            navigationBar
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("\(index + 1) / \(questions.count)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Chiqish") { confirmQuit = true }
            }
            ToolbarItem(placement: .principal) {
                timerLabel
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showMap = true
                } label: {
                    Image(systemName: "square.grid.3x3.fill")
                }
                .accessibilityLabel("Savollar xaritasi")
            }
        }
        .sheet(isPresented: $showMap) {
            QuestionMapView(questions: questions, answers: answers, current: index) { selected in
                go(to: selected)
                showMap = false
            } onSubmit: {
                showMap = false
                confirmSubmit = true
            }
            .presentationDetents([.medium, .large])
        }
        .confirmationDialog("Imtihonni yakunlaysizmi?", isPresented: $confirmSubmit, titleVisibility: .visible) {
            Button("Yakunlash") { submit() }
            Button("Davom etish", role: .cancel) {}
        } message: {
            Text(unansweredCount > 0 ? "Javob berilmagan savollar: \(unansweredCount) ta." : "Barcha savollarga javob berdingiz.")
        }
        .confirmationDialog("Imtihondan chiqasizmi?", isPresented: $confirmQuit, titleVisibility: .visible) {
            Button("Chiqish (natija saqlanmaydi)", role: .destructive) { dismiss() }
            Button("Davom etish", role: .cancel) {}
        }
    }

    private var timerLabel: some View {
        let seconds = Int(remaining)
        let isLow = remaining < 5 * 60
        return Label(String(format: "%02d:%02d", seconds / 60, seconds % 60), systemImage: "timer")
            .font(.headline.monospacedDigit())
            .foregroundStyle(isLow ? Color.red : Color.primary)
            .accessibilityLabel("Qolgan vaqt: \(seconds / 60) daqiqa")
    }

    private var navigationBar: some View {
        HStack(spacing: 12) {
            Button {
                go(to: index - 1)
            } label: {
                Label("Oldingi", systemImage: "chevron.left")
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.bordered)
            .disabled(index == 0)

            if index + 1 < questions.count {
                Button {
                    go(to: index + 1)
                } label: {
                    Label("Keyingi", systemImage: "chevron.right")
                        .labelStyle(TrailingIconLabelStyle())
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button {
                    confirmSubmit = true
                } label: {
                    Text("Yakunlash")
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.correct)
            }
        }
        .font(.headline)
        .padding()
        .background(.bar)
    }

    private func answerBinding(for question: Question) -> Binding<Int?> {
        Binding(
            get: { answers[question.id] },
            set: { answers[question.id] = $0 }
        )
    }

    private func go(to newIndex: Int) {
        guard questions.indices.contains(newIndex) else { return }
        speech.stop()
        index = newIndex
    }

    private func submit() {
        guard result == nil else { return }
        speech.stop()
        result = StudyStore(context: context).saveExam(
            format: format,
            questions: questions,
            answers: answers,
            startedAt: startedAt
        )
    }
}

private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.title
            configuration.icon
        }
    }
}

/// Savollar xaritasi: qaysilariga javob berilgan, qaysilari yo'q.
struct QuestionMapView: View {
    let questions: [Question]
    let answers: [String: Int]
    let current: Int
    var onSelect: (Int) -> Void
    var onSubmit: () -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 5)

    var body: some View {
        NavigationStack {
            ScrollView {
                ForEach(ExamSection.allCases, id: \.self) { section in
                    let indices = questions.indices.filter { questions[$0].section == section }
                    if !indices.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("\(section.titleKo) · \(section.titleUz)").font(.headline)
                            LazyVGrid(columns: columns, spacing: 10) {
                                ForEach(indices, id: \.self) { i in
                                    let answered = answers[questions[i].id] != nil
                                    Button {
                                        onSelect(i)
                                    } label: {
                                        Text("\(i + 1)")
                                            .font(.headline.monospacedDigit())
                                            .frame(maxWidth: .infinity, minHeight: 44)
                                            .foregroundStyle(answered ? Color.white : Color.primary)
                                            .background(answered ? Color.accentColor : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
                                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(i == current ? Color.orange : .clear, lineWidth: 3))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Savollar")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                Button("Imtihonni yakunlash", action: onSubmit)
                    .buttonStyle(.primary(Theme.correct))
                    .padding()
                    .background(.bar)
            }
        }
    }
}
