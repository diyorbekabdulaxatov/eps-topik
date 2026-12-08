import EPSCore
import SwiftData
import SwiftUI

/// Takrorlash to'plami: navigatsiya uchun qiymat turi.
struct ReviewSet: Identifiable, Hashable {
    let id = UUID()
    var title: String
    var wordIds: [String]
}

/// So'z kartochkalari: koreyscha so'z -> javobni ochish -> o'zini baholash (FSRS).
struct ReviewSessionView: View {
    let set: ReviewSet

    @Environment(ContentStore.self) private var content
    @Environment(SpeechService.self) private var speech
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.autoPlayAudio) private var autoPlay = SettingsDefault.autoPlayAudio
    @AppStorage(SettingsKey.speechRate) private var rate = SettingsDefault.speechRate

    @State private var queue: [String] = []
    @State private var started = false
    @State private var revealed = false
    @State private var reviewed = 0
    @State private var remembered = 0

    /// Shu vaqt ichida qaytadigan kartochkalar (o'rganish qadamlari) sessiya oxiriga qo'yiladi.
    private let requeueHorizon: TimeInterval = 20 * 60

    var body: some View {
        Group {
            if let id = queue.first, let word = content.word(id) {
                cardScreen(word)
            } else if started {
                ReviewSummaryView(reviewed: reviewed, remembered: remembered) { dismiss() }
            } else {
                ProgressView()
            }
        }
        .navigationTitle(set.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if !queue.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Text("\(queue.count) qoldi")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .onAppear {
            guard !started else { return }
            queue = set.wordIds.filter { content.word($0) != nil }
            started = true
            speakCurrentIfNeeded()
        }
        .onDisappear { speech.stop() }
    }

    private func cardScreen(_ word: Word) -> some View {
        VStack(spacing: 16) {
            ScrollView {
                VStack(spacing: 20) {
                    if let unit = content.unit(forWord: word.id) {
                        Label(unit.titleUz, systemImage: unit.symbol)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    VStack(spacing: 8) {
                        Text(word.ko)
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .minimumScaleFactor(0.5)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                        if let pos = word.pos {
                            Text(pos)
                                .font(.caption.weight(.medium))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Color.accentColor.opacity(0.12), in: Capsule())
                        }
                        SpeakButton(text: word.ko, font: .title2)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)

                    if revealed {
                        VStack(alignment: .leading, spacing: 14) {
                            Text(word.uz)
                                .font(.title2.weight(.semibold))
                                .frame(maxWidth: .infinity, alignment: .center)
                                .multilineTextAlignment(.center)
                            if let example = word.example {
                                Divider()
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(example.ko).font(.body.weight(.medium))
                                        Text(example.uz).font(.subheadline).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    SpeakButton(text: example.ko, font: .body)
                                }
                            }
                        }
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .cardStyle(padding: 20)
                .padding()
            }

            Group {
                if revealed {
                    ratingButtons(for: word.id)
                } else {
                    Button("Javobni ko'rsatish") {
                        withAnimation(.snappy) { revealed = true }
                    }
                    .buttonStyle(.primary)
                }
            }
            .padding([.horizontal, .bottom])
        }
    }

    private func ratingButtons(for id: String) -> some View {
        let now = Date()
        let store = StudyStore(context: context)
        let preview = store.scheduler.preview(store.memory(for: id, now: now), at: now)
        return HStack(spacing: 8) {
            ForEach(Rating.allCases, id: \.self) { rating in
                Button {
                    grade(id, rating)
                } label: {
                    VStack(spacing: 4) {
                        Text(rating.titleUz).font(.subheadline.weight(.semibold))
                        Text((preview[rating] ?? now).timeIntervalSince(now).shortIntervalText)
                            .font(.caption2)
                            .opacity(0.85)
                    }
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .foregroundStyle(.white)
                    .background(color(for: rating), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .sensoryFeedback(.selection, trigger: reviewed)
    }

    private func color(for rating: Rating) -> Color {
        switch rating {
        case .again: .red
        case .hard: .orange
        case .good: .green
        case .easy: .blue
        }
    }

    private func grade(_ id: String, _ rating: Rating) {
        let now = Date()
        let next = StudyStore(context: context).review(itemId: id, kind: .word, rating: rating, now: now)
        reviewed += 1
        if rating != .again { remembered += 1 }
        withAnimation(.snappy) {
            queue.removeFirst()
            if next.due <= now.addingTimeInterval(requeueHorizon) {
                queue.append(id)
            }
            revealed = false
        }
        speakCurrentIfNeeded()
    }

    private func speakCurrentIfNeeded() {
        guard autoPlay, let id = queue.first, let word = content.word(id) else { return }
        speech.speak(word.ko, rate: rate)
    }
}

struct ReviewSummaryView: View {
    let reviewed: Int
    let remembered: Int
    var onDone: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 72))
                .foregroundStyle(Theme.correct)
                .symbolEffect(.bounce, value: reviewed)
            Text(reviewed == 0 ? "Hozircha takrorlash yo'q" : "Bugungi takrorlash tugadi!")
                .font(.title2.bold())
            if reviewed > 0 {
                Text("\(reviewed) ta baho · \(remembered) tasi esda qolgan")
                    .foregroundStyle(.secondary)
            }
            Text("Keyingi takrorlash vaqtini ilova o'zi hisoblaydi. Ertaga qaytib keling!")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
            Button("Tayyor", action: onDone)
                .buttonStyle(.primary)
        }
        .padding()
    }
}
