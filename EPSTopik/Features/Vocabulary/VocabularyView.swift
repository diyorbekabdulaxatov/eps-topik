import EPSCore
import SwiftData
import SwiftUI

struct VocabularyView: View {
    @Environment(ContentStore.self) private var content
    @Environment(EntitlementStore.self) private var entitlements
    @Query private var cards: [StudyCard]
    @AppStorage(SettingsKey.newWordsPerDay) private var newPerDay = SettingsDefault.newWordsPerDay
    @AppStorage(SettingsKey.hangeulCompleted) private var hangeulCompleted = ""
    @State private var activeSet: ReviewSet?
    @State private var paywallReason: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    todayCard
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                Section {
                    NavigationLink {
                        HangeulCourseView()
                    } label: {
                        HStack(spacing: 14) {
                            Text("한")
                                .font(.title2.bold())
                                .foregroundStyle(.white)
                                .frame(width: 40, height: 40)
                                .background(Color.orange, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Hangeul alifbosi").font(.headline)
                                Text("\(hangeulCompleted.idSet.count) / \(content.hangeul.lessons.count) dars · bepul")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section {
                    ForEach(content.units) { unit in
                        if AccessPolicy.standard.isUnitLocked(number: unit.number, isPremium: entitlements.isPremium) {
                            Button {
                                paywallReason = "\"\(unit.titleUz)\" mavzusi Premium'da ochiladi"
                            } label: {
                                UnitRow(unit: unit, learned: learnedCount(in: unit), isLocked: true)
                            }
                            .buttonStyle(.plain)
                        } else {
                            NavigationLink(value: unit) {
                                UnitRow(unit: unit, learned: learnedCount(in: unit))
                            }
                        }
                    }
                } header: {
                    Text("Mavzular")
                } footer: {
                    Text("So'zlar EPS-TOPIK darsligi mavzulari asosida tanlangan. Tarjima va misollar ilova uchun mustaqil tayyorlangan.")
                }
            }
            .navigationTitle("Lug'at")
            .navigationDestination(for: VocabularyUnit.self) { unit in
                UnitDetailView(unit: unit)
            }
            .navigationDestination(item: $activeSet) { set in
                ReviewSessionView(set: set)
            }
            .sheet(isPresented: Binding(get: { paywallReason != nil }, set: { if !$0 { paywallReason = nil } })) {
                PaywallView(reason: paywallReason)
            }
        }
    }

    private var todayCard: some View {
        let queue = StudyStore.vocabularyQueue(
            wordIds: content.availableWordIds(isPremium: entitlements.isPremium),
            cards: cards,
            newPerDay: newPerDay
        )
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Bugungi takrorlash").font(.headline)
                    Text("Takrorlash: \(queue.dueIds.count) · Yangi: \(queue.newIds.count)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "rectangle.stack.fill")
                    .font(.title)
                    .foregroundStyle(Color.accentColor)
            }
            Button(queue.isEmpty ? "Bugun hammasi takrorlandi" : "Boshlash (\(queue.count))") {
                activeSet = ReviewSet(title: "Takrorlash", wordIds: queue.allIds)
            }
            .buttonStyle(.primary)
            .disabled(queue.isEmpty)
        }
        .cardStyle()
    }

    private func learnedCount(in unit: VocabularyUnit) -> Int {
        let ids = Set(unit.words.map(\.id))
        return cards.filter { $0.kind == .word && $0.phase == .review && ids.contains($0.itemId) }.count
    }
}

struct UnitRow: View {
    let unit: VocabularyUnit
    let learned: Int
    var isLocked = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: unit.symbol)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: 40, height: 40)
                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text("\(unit.number). \(unit.titleUz)").font(.headline)
                Text(unit.titleKo).font(.subheadline).foregroundStyle(.secondary)
                ProgressView(value: Double(learned), total: Double(max(unit.words.count, 1)))
                    .tint(learned == unit.words.count ? Theme.correct : .accentColor)
            }
            if isLocked {
                Image(systemName: "lock.fill")
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Premium")
            } else {
                Text("\(learned)/\(unit.words.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .contentShape(Rectangle())
        .padding(.vertical, 4)
    }
}

struct UnitDetailView: View {
    let unit: VocabularyUnit
    @Query private var cards: [StudyCard]
    @State private var activeSet: ReviewSet?

    var body: some View {
        List {
            Section {
                Button("Shu mavzuni o'rganish") {
                    activeSet = ReviewSet(title: unit.titleUz, wordIds: studyIds)
                }
                .buttonStyle(.primary)
                .disabled(studyIds.isEmpty)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } footer: {
                Text(studyIds.isEmpty
                     ? "Bu mavzudagi barcha so'zlar o'rganilgan. Ular vaqti kelganda umumiy takrorlashda chiqadi."
                     : "Yangi va takrorlash vaqti kelgan so'zlar: \(studyIds.count) ta.")
            }

            Section("So'zlar") {
                ForEach(unit.words) { word in
                    WordRow(word: word, phase: phase(of: word.id))
                }
            }
        }
        .navigationTitle(unit.titleUz)
        .navigationDestination(item: $activeSet) { set in
            ReviewSessionView(set: set)
        }
    }

    /// Mavzu ichida: hali boshlanmagan yoki muddati kelgan so'zlar.
    private var studyIds: [String] {
        let now = Date()
        let byId = Dictionary(cards.map { ($0.itemId, $0) }, uniquingKeysWith: { first, _ in first })
        return unit.words.map(\.id).filter { id in
            guard let card = byId[id] else { return true }
            return card.phase == .new || card.due <= now
        }
    }

    private func phase(of id: String) -> CardPhase {
        cards.first { $0.itemId == id }?.phase ?? .new
    }
}

struct WordRow: View {
    let word: Word
    let phase: CardPhase

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(word.ko).font(.title3.weight(.semibold))
                Text(word.uz).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            SpeakButton(text: word.ko, font: .body)
        }
    }

    private var color: Color {
        switch phase {
        case .new: Color(.systemGray4)
        case .learning, .relearning: .orange
        case .review: Theme.correct
        }
    }
}

#Preview {
    VocabularyView()
        .environment(ContentStore())
        .environment(SpeechService())
        .environment(EntitlementStore())
        .modelContainer(PreviewData.container)
}
