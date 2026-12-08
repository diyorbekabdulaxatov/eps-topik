import EPSCore
import SwiftData
import SwiftUI

/// Bitta dars: 1) yangi so'zlar 2) grammatika 3) dialog 4) mashq -> natija (yulduzlar, XP).
struct LessonFlowView: View {
    let lesson: Lesson
    /// Natija ekranidagi "Keyingi dars" tugmasi.
    var onOpenLesson: (Lesson) -> Void = { _ in }

    @Environment(ContentStore.self) private var content
    @Environment(SpeechService.self) private var speech
    @Environment(EntitlementStore.self) private var entitlements
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.speechRate) private var rate = SettingsDefault.speechRate

    enum Step: Int, CaseIterable {
        case words, grammar, dialogue, quiz, result

        var title: String {
            switch self {
            case .words: "Yangi so'zlar"
            case .grammar: "Grammatika"
            case .dialogue: "Dialog"
            case .quiz: "Mashq"
            case .result: "Natija"
            }
        }
    }

    @State private var step: Step = .words
    @State private var wordPage = 0
    @State private var showTranslation = false
    @State private var quiz: [Question] = []
    @State private var quizIndex = 0
    @State private var selection: Int?
    @State private var revealed = false
    @State private var correctCount = 0
    @State private var earnedXP = 0
    @State private var showPaywall = false

    private var unit: VocabularyUnit? { content.unit(id: lesson.unitId) }

    var body: some View {
        VStack(spacing: 0) {
            if step != .result {
                stepIndicator
            }
            Group {
                switch step {
                case .words: wordsStep
                case .grammar: grammarStep
                case .dialogue: dialogueStep
                case .quiz: quizStep
                case .result: resultStep
                }
            }
            .frame(maxHeight: .infinity)
            .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity))
            .id(step)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("\(lesson.number). \(lesson.titleUz)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .onDisappear { speech.stop() }
        .sheet(isPresented: $showPaywall) {
            PaywallView(reason: "Siz \(AccessPolicy.standard.freeUnitCount) ta bepul darsni tugatdingiz! Qolgan darslar, cheksiz mashq va mock imtihonlar Premium'da.")
        }
    }

    // MARK: Qadamlar ko'rsatkichi

    private var stepIndicator: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                ForEach([Step.words, .grammar, .dialogue, .quiz], id: \.self) { item in
                    Capsule()
                        .fill(item.rawValue <= step.rawValue ? Color.accentColor : Color(.systemGray5))
                        .frame(height: 6)
                }
            }
            Text("\(step.rawValue + 1)/4 · \(step.title)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private func next(_ target: Step) {
        speech.stop()
        withAnimation(.snappy) { step = target }
    }

    // MARK: 1. So'zlar

    private var wordsStep: some View {
        let words = unit?.words ?? []
        return VStack(spacing: 12) {
            Text(lesson.goalUz)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .padding(.top, 8)
            TabView(selection: $wordPage) {
                ForEach(Array(words.enumerated()), id: \.element.id) { index, word in
                    wordCard(word)
                        .padding(.horizontal)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .onChange(of: wordPage) { _, page in
                if words.indices.contains(page) { speech.speak(words[page].ko, rate: rate) }
            }
            .onAppear {
                if let first = words.first { speech.speak(first.ko, rate: rate) }
            }

            Button(wordPage + 1 < words.count ? "Keyingi so'z" : "Grammatikaga o'tish") {
                if wordPage + 1 < words.count {
                    withAnimation { wordPage += 1 }
                } else {
                    StudyStore(context: context).introduceWords(words.map(\.id))
                    next(.grammar)
                }
            }
            .buttonStyle(.primary)
            .padding([.horizontal, .bottom])
        }
    }

    private func wordCard(_ word: Word) -> some View {
        VStack(spacing: 16) {
            Spacer(minLength: 0)
            Text(word.ko)
                .font(.system(size: 52, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            SpeakButton(text: word.ko, font: .title)
            Text(word.uz)
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
            if let example = word.example {
                VStack(spacing: 4) {
                    HStack {
                        Text(example.ko).font(.body.weight(.medium))
                        SpeakButton(text: example.ko, font: .callout)
                    }
                    Text(example.uz).font(.subheadline).foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                .padding(.top, 8)
            }
            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.bottom, 44)
    }

    // MARK: 2. Grammatika

    private var grammarStep: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 16) {
                    ForEach(lesson.grammar) { point in
                        VStack(alignment: .leading, spacing: 12) {
                            Text(point.pattern)
                                .font(.title2.bold())
                                .foregroundStyle(Color.accentColor)
                            Text(point.titleUz)
                                .font(.headline)
                            Text(point.explanationUz)
                                .font(.body)
                                .fixedSize(horizontal: false, vertical: true)
                            Divider()
                            ForEach(point.examples, id: \.self) { example in
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(example.ko).font(.body.weight(.semibold))
                                        Text(example.uz).font(.subheadline).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    SpeakButton(text: example.ko, font: .body)
                                }
                            }
                        }
                        .cardStyle(padding: 18)
                    }
                }
                .padding()
            }
            Button("Dialogga o'tish") { next(.dialogue) }
                .buttonStyle(.primary)
                .padding()
                .background(.bar)
        }
    }

    // MARK: 3. Dialog

    private var dialogueStep: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(lesson.dialogue.titleUz).font(.title3.bold())
                    ListenButton(script: lesson.dialogue.script)
                    Toggle("Tarjimani ko'rsatish", isOn: $showTranslation.animation())
                        .font(.subheadline)
                    ForEach(Array(lesson.dialogue.lines.enumerated()), id: \.offset) { _, line in
                        dialogueBubble(line)
                    }
                }
                .padding()
            }
            Button("Mashqqa o'tish") { startQuiz() }
                .buttonStyle(.primary)
                .padding()
                .background(.bar)
        }
    }

    private func dialogueBubble(_ line: Dialogue.Line) -> some View {
        let isWoman = line.speaker == .woman
        return HStack {
            if isWoman { Spacer(minLength: 40) }
            VStack(alignment: .leading, spacing: 4) {
                Text(line.ko).font(.body.weight(.medium))
                if showTranslation {
                    Text(line.uz).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .background(
                (isWoman ? Theme.listening : Theme.reading).opacity(0.12),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .onTapGesture { speech.speak(line.ko, rate: rate) }
            if !isWoman { Spacer(minLength: 40) }
        }
    }

    // MARK: 4. Mashq

    private func startQuiz() {
        guard let unit else { return }
        quiz = LessonQuizBuilder.build(lesson: lesson, unit: unit, bank: content.questionBank)
        quizIndex = 0
        correctCount = 0
        selection = nil
        revealed = false
        next(.quiz)
    }

    @ViewBuilder
    private var quizStep: some View {
        if quiz.indices.contains(quizIndex) {
            let question = quiz[quizIndex]
            VStack(spacing: 0) {
                ScrollView {
                    QuestionContentView(
                        question: question,
                        number: quizIndex + 1,
                        selection: $selection,
                        reveal: revealed,
                        isLocked: revealed
                    )
                    .padding()
                    .id(question.id)
                }
                VStack {
                    if revealed {
                        Button(quizIndex + 1 < quiz.count ? "Keyingi" : "Natijani ko'rish") {
                            speech.stop()
                            if quizIndex + 1 < quiz.count {
                                withAnimation {
                                    quizIndex += 1
                                    selection = nil
                                    revealed = false
                                }
                            } else {
                                finish()
                            }
                        }
                        .buttonStyle(.primary)
                    } else {
                        Button("Tekshirish") {
                            StudyStore(context: context).recordAnswer(to: question, chosen: selection, mode: .lesson)
                            if question.isCorrect(selection) { correctCount += 1 }
                            withAnimation { revealed = true }
                        }
                        .buttonStyle(.primary)
                        .disabled(selection == nil)
                    }
                }
                .padding()
                .background(.bar)
            }
            .sensoryFeedback(trigger: revealed) { _, isRevealed in
                guard isRevealed else { return nil }
                return question.isCorrect(selection) ? .success : .error
            }
        } else {
            ProgressView()
        }
    }

    private func finish() {
        earnedXP = StudyStore(context: context).completeLesson(lesson, correct: correctCount, total: quiz.count)
        next(.result)
    }

    // MARK: Natija

    private var stars: Int { LessonScoring.stars(correct: correctCount, total: quiz.count) }

    private var nextLesson: Lesson? {
        content.lessons.lessons.first { $0.number == lesson.number + 1 }
    }

    /// Bepul darslarning oxirgisi tugadi: sinov taklifi uchun eng yaxshi payt.
    private var reachedFreeLimit: Bool {
        guard let nextLesson else { return false }
        return stars > 0 && AccessPolicy.standard.isLessonLocked(number: nextLesson.number, isPremium: entitlements.isPremium)
    }

    private var resultStep: some View {
        VStack(spacing: 20) {
            Spacer()
            HStack(spacing: 12) {
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: i < stars ? "star.fill" : "star")
                        .font(.system(size: i == 1 ? 64 : 48))
                        .foregroundStyle(i < stars ? Color.yellow : Color(.systemGray4))
                        .symbolEffect(.bounce, options: .speed(0.8), value: step)
                        .offset(y: i == 1 ? -12 : 0)
                }
            }
            Text(stars > 0 ? "Dars o'tildi!" : "Yana bir urinib ko'ring")
                .font(.title.bold())
            Text("\(correctCount) / \(quiz.count) to'g'ri · +\(earnedXP) XP")
                .font(.headline)
                .foregroundStyle(.secondary)
            if stars == 0 {
                Text("Keyingi dars ochilishi uchun kamida \(Int(LessonScoring.passRatio * 100))% kerak.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            if reachedFreeLimit {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Bepul darslar tugadi", systemImage: "crown.fill")
                        .font(.headline)
                        .foregroundStyle(.orange)
                    Text("Siz zo'r boshladingiz! Yana \(content.lessons.lessons.count - lesson.number) ta dars, cheksiz mashq va mock imtihonlar Premium'da. 7 kun bepul sinab ko'ring.")
                        .font(.subheadline)
                }
                .cardStyle()
            }
            Spacer()

            VStack(spacing: 10) {
                if stars > 0, let nextLesson {
                    if reachedFreeLimit {
                        Button("Premium'ni bepul sinash") { showPaywall = true }
                            .buttonStyle(.primary(.orange))
                    } else {
                        Button("Keyingi dars: \(nextLesson.titleUz)") { onOpenLesson(nextLesson) }
                            .buttonStyle(.primary)
                    }
                }
                Button(stars > 0 ? "Darslarga qaytish" : "Qayta urinish") {
                    if stars > 0 { dismiss() } else { startQuiz() }
                }
                .buttonStyle(PrimaryButtonStyle(tint: stars > 0 ? Color(.systemGray) : .accentColor))
                if stars == 0 {
                    Button("So'zlarni qayta ko'rish") {
                        wordPage = 0
                        next(.words)
                    }
                    .font(.subheadline)
                }
            }
        }
        .padding()
        .sensoryFeedback(.success, trigger: step == .result && stars > 0)
    }
}
