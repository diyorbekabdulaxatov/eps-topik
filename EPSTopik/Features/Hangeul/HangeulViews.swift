import EPSCore
import SwiftData
import SwiftUI

/// Hangeul kursi: darslar ro'yxati (bepul).
struct HangeulCourseView: View {
    @Environment(ContentStore.self) private var content
    @AppStorage(SettingsKey.hangeulCompleted) private var completedRaw = ""

    var body: some View {
        let completed = completedRaw.idSet
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Koreys alifbosi 24 ta asosiy harfdan iborat va bir necha kunda o'rganiladi. Har bir darsda harflarni eshitasiz, keyin qisqa mashq qilasiz.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    ProgressView(value: Double(completed.count), total: Double(max(content.hangeul.lessons.count, 1)))
                    Text("\(completed.count) / \(content.hangeul.lessons.count) dars")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section("Darslar") {
                ForEach(content.hangeul.lessons) { lesson in
                    // Bu ekran Darslar/Bugun/Lug'at bo'limlaridan "view" usulida ochiladi
                    // (navigationDestination(isPresented:) / NavigationLink { }). U yerda
                    // NavigationLink(value:) ishlamaydi, shuning uchun manzilni to'g'ridan-to'g'ri beramiz.
                    NavigationLink {
                        HangeulLessonView(lesson: lesson)
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(completed.contains(lesson.id) ? Theme.correct : Color.accentColor.opacity(0.12))
                                if completed.contains(lesson.id) {
                                    Image(systemName: "checkmark").font(.headline).foregroundStyle(.white)
                                } else {
                                    Text("\(lesson.number)").font(.headline).foregroundStyle(Color.accentColor)
                                }
                            }
                            .frame(width: 38, height: 38)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lesson.titleUz).font(.headline)
                                Text(lesson.summaryUz).font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .navigationTitle("Hangeul alifbosi")
    }
}

struct HangeulLessonView: View {
    let lesson: HangeulLesson

    @Environment(ContentStore.self) private var content
    @Environment(SpeechService.self) private var speech
    @AppStorage(SettingsKey.speechRate) private var rate = SettingsDefault.speechRate
    @State private var selected: HangeulLetter?
    @State private var quiz: HangeulQuizSession?

    private let columns = [GridItem(.adaptive(minimum: 76), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Label {
                    Text(lesson.tipUz).font(.subheadline)
                } icon: {
                    Image(systemName: "lightbulb.fill").foregroundStyle(.yellow)
                }
                .cardStyle()

                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(lesson.letters) { letter in
                        Button {
                            selected = letter
                            speech.speak(letter.sound, rate: rate * 0.85)
                        } label: {
                            VStack(spacing: 4) {
                                Text(letter.symbol)
                                    .font(.system(size: 38, weight: .semibold))
                                Text(letter.romanization)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, minHeight: 88)
                            .foregroundStyle(.primary)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(selected == letter ? Color.accentColor : .clear, lineWidth: 2)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("\(letter.symbol), \(letter.romanization)"))
                    }
                }

                if let letter = selected {
                    letterDetail(letter)
                        .transition(.opacity)
                } else {
                    Text("Harfni bosing — talaffuzini eshitasiz.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom) {
            Button("Mashqni boshlash") {
                quiz = HangeulQuizSession(
                    lesson: lesson,
                    items: HangeulQuizBuilder.build(lesson: lesson, pool: content.hangeulPool(upTo: lesson))
                )
            }
            .buttonStyle(.primary)
            .padding()
            .background(.bar)
        }
        .navigationTitle(lesson.titleUz)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .navigationDestination(item: $quiz) { session in
            HangeulQuizView(session: session)
        }
        .animation(.snappy, value: selected)
    }

    private func letterDetail(_ letter: HangeulLetter) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(letter.symbol).font(.system(size: 44, weight: .bold))
                Text("[\(letter.romanization)]").font(.title3).foregroundStyle(.secondary)
                Spacer()
                SpeakButton(text: letter.sound)
            }
            Text(letter.noteUz).font(.body)
            if let example = letter.example {
                Divider()
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(example.ko).font(.title3.weight(.semibold))
                        Text(example.uz).font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    SpeakButton(text: example.ko, font: .body)
                }
            }
        }
        .cardStyle()
    }
}

struct HangeulQuizSession: Identifiable, Hashable {
    let id = UUID()
    let lesson: HangeulLesson
    let items: [HangeulQuizBuilder.Item]
}

struct HangeulQuizView: View {
    let session: HangeulQuizSession

    @Environment(\.modelContext) private var context
    @Environment(SpeechService.self) private var speech
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.speechRate) private var rate = SettingsDefault.speechRate
    @AppStorage(SettingsKey.hangeulCompleted) private var completedRaw = ""
    @State private var index = 0
    @State private var chosen: Int?
    @State private var correctCount = 0

    /// Dars "o'tilgan" hisoblanishi uchun kerakli natija.
    static let passRatio = 0.8

    private var isFinished: Bool { index >= session.items.count }

    var body: some View {
        Group {
            if isFinished {
                summary
            } else {
                itemScreen(session.items[index])
            }
        }
        .navigationTitle("\(session.lesson.number)-dars mashqi")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .background(Color(.systemGroupedBackground))
        .onDisappear { speech.stop() }
    }

    private func itemScreen(_ item: HangeulQuizBuilder.Item) -> some View {
        VStack(spacing: 20) {
            ProgressView(value: Double(index), total: Double(session.items.count))
            Spacer(minLength: 0)
            switch item.kind {
            case .listenPickLetter:
                Text("Eshiting va harfni tanlang").font(.headline)
                Button {
                    speech.speak(item.letter.sound, rate: rate * 0.85)
                } label: {
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.system(size: 44))
                        .frame(width: 120, height: 120)
                        .background(Theme.listening.opacity(0.15), in: Circle())
                        .foregroundStyle(Theme.listening)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Qayta eshitish")
                .onAppear { speech.speak(item.letter.sound, rate: rate * 0.85) }
            case .letterPickRomanization:
                Text("Bu harf qanday o'qiladi?").font(.headline)
                Text(item.letter.symbol)
                    .font(.system(size: 96, weight: .bold))
                    .frame(width: 160, height: 160)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
            }
            Spacer(minLength: 0)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(item.options.indices, id: \.self) { optionIndex in
                    optionButton(item, optionIndex)
                }
            }
            Button(index + 1 < session.items.count ? "Keyingi" : "Natija") {
                speech.stop()
                withAnimation {
                    index += 1
                    chosen = nil
                }
            }
            .buttonStyle(.primary)
            .opacity(chosen == nil ? 0 : 1)
            .disabled(chosen == nil)
        }
        .padding()
        .id(item.id)
        .sensoryFeedback(trigger: chosen) { _, new in
            guard let new else { return nil }
            return new == item.answer ? .success : .error
        }
    }

    private func optionButton(_ item: HangeulQuizBuilder.Item, _ optionIndex: Int) -> some View {
        let option = item.options[optionIndex]
        let label = item.kind == .listenPickLetter ? option.symbol : option.romanization
        let tint: Color = {
            guard let chosen else { return .secondary }
            if optionIndex == item.answer { return Theme.correct }
            if optionIndex == chosen { return Theme.wrong }
            return .secondary
        }()
        return Button {
            guard chosen == nil else { return }
            chosen = optionIndex
            if optionIndex == item.answer { correctCount += 1 }
            if item.kind == .letterPickRomanization {
                speech.speak(item.letter.sound, rate: rate * 0.85)
            }
        } label: {
            Text(label)
                .font(item.kind == .listenPickLetter ? .system(size: 36, weight: .semibold) : .title2.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 72)
                .foregroundStyle(.primary)
                .background(tint.opacity(chosen == nil ? 0.06 : 0.15), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(tint.opacity(chosen == nil ? 0.3 : 1), lineWidth: chosen == nil ? 1 : 2)
                )
        }
        .buttonStyle(.plain)
    }

    private var summary: some View {
        let total = max(session.items.count, 1)
        let ratio = Double(correctCount) / Double(total)
        let passed = ratio >= Self.passRatio
        return VStack(spacing: 20) {
            Spacer()
            Image(systemName: passed ? "checkmark.seal.fill" : "arrow.clockwise.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(passed ? Theme.correct : Color.orange)
            Text("\(correctCount) / \(session.items.count)")
                .font(.largeTitle.bold())
                .monospacedDigit()
            Text(passed ? "Dars o'tildi! Keyingi darsga o'tishingiz mumkin." : "Yana bir marta mashq qiling: dars o'tilishi uchun 80% kerak.")
                .font(.headline)
                .multilineTextAlignment(.center)
            Spacer()
            Button("Tayyor") { dismiss() }
                .buttonStyle(.primary)
        }
        .padding()
        .onAppear {
            guard passed else { return }
            var completed = completedRaw.idSet
            if !completed.contains(session.lesson.id) {
                StudyStore(context: context).awardXP(XPRules.hangeulLessonCompleted)
            }
            completed.insert(session.lesson.id)
            completedRaw = completed.joinedIds
        }
    }
}
