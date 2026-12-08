import EPSCore
import SwiftData
import SwiftUI

struct TodayView: View {
    var selectTab: (RootView.AppTab) -> Void = { _ in }

    @Environment(ContentStore.self) private var content
    @Environment(EntitlementStore.self) private var entitlements
    @Query private var cards: [StudyCard]
    @Query private var activities: [DailyActivity]
    @Query(sort: \ExamRecord.date, order: .reverse) private var exams: [ExamRecord]
    @Query(sort: \QuestionAttempt.date, order: .reverse) private var attempts: [QuestionAttempt]
    @AppStorage(SettingsKey.newWordsPerDay) private var newPerDay = SettingsDefault.newWordsPerDay
    @AppStorage(SettingsKey.examDate) private var examDateValue = 0.0
    @AppStorage(SettingsKey.sector) private var sectorRaw = SettingsDefault.sector
    @AppStorage(SettingsKey.knowsHangeul) private var knowsHangeul = false
    @AppStorage(SettingsKey.hangeulCompleted) private var hangeulCompleted = ""
    @State private var activeSet: ReviewSet?
    @State private var showHangeul = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let examDate = examDateValue.storedDate {
                        countdownCard(examDate)
                    }
                    streakCard
                    if showsHangeulCard {
                        hangeulCard
                    }
                    reviewCard
                    HStack(spacing: 12) {
                        shortcut("Mashq", subtitle: "10 ta savol", systemImage: "pencil.and.list.clipboard", tint: .teal) {
                            selectTab(.practice)
                        }
                        shortcut("Mock imtihon", subtitle: lastExamText, systemImage: "timer", tint: .purple) {
                            selectTab(.exam)
                        }
                    }
                    estimateCard
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Bugun")
            .navigationDestination(item: $activeSet) { set in
                ReviewSessionView(set: set)
            }
            .navigationDestination(isPresented: $showHangeul) {
                HangeulCourseView()
            }
        }
    }

    // MARK: Kartochkalar

    private var streakCard: some View {
        let streak = StreakCalculator.currentStreak(activeDays: StudyStore.activeDays(activities), today: .now)
        let today = activities.first { Calendar.current.isDateInToday($0.day) }
        let didStudyToday = (today?.reviews ?? 0) + (today?.answers ?? 0) > 0
        return HStack(spacing: 16) {
            Image(systemName: "flame.fill")
                .font(.system(size: 40))
                .foregroundStyle(streak > 0 ? Color.orange : Color(.systemGray3))
                .symbolEffect(.bounce, value: streak)
            VStack(alignment: .leading, spacing: 4) {
                Text(streak == 0 ? "Bugun boshlang!" : "\(streak) kunlik seriya")
                    .font(.title3.bold())
                Text(didStudyToday
                     ? "Bugun: \(today?.reviews ?? 0) ta takrorlash, \(today?.answers ?? 0) ta savol"
                     : "Har kuni 15 daqiqa — imtihongacha eng samarali yo'l.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .cardStyle()
    }

    private var reviewCard: some View {
        let queue = StudyStore.vocabularyQueue(
            wordIds: content.availableWordIds(isPremium: entitlements.isPremium),
            cards: cards,
            newPerDay: newPerDay
        )
        return VStack(alignment: .leading, spacing: 14) {
            Label("So'z takrorlash", systemImage: "rectangle.stack.fill")
                .font(.headline)
            HStack(spacing: 10) {
                pill("\(queue.dueIds.count)", "takrorlash", .blue)
                pill("\(queue.newIds.count)", "yangi so'z", .green)
            }
            Button(queue.isEmpty ? "Bugungi so'zlar tugadi" : "Boshlash") {
                activeSet = ReviewSet(title: "Takrorlash", wordIds: queue.allIds)
            }
            .buttonStyle(.primary)
            .disabled(queue.isEmpty)
        }
        .cardStyle()
    }

    private var estimateCard: some View {
        let answers = attempts.prefix(400).map {
            ScoreEstimator.Answer(section: $0.section, isCorrect: $0.isCorrect, date: $0.date)
        }
        let estimate = ScoreEstimator.estimate(answers: Array(answers))
        return VStack(alignment: .leading, spacing: 8) {
            Label("Taxminiy ball", systemImage: "chart.line.uptrend.xyaxis")
                .font(.headline)
            if let estimate {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("~\(Int(estimate.rounded()))")
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                    Text("/ 100").foregroundStyle(.secondary)
                }
                Text("Oxirgi javoblaringiz asosida: hozir imtihon bo'lsa, taxminan shuncha ball.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("Har bir bo'limda kamida \(ScoreEstimator.minimumAnswersPerSection) ta savolga javob bering — ilova ballingizni taxmin qiladi.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .cardStyle()
    }

    private var showsHangeulCard: Bool {
        !knowsHangeul && hangeulCompleted.idSet.count < content.hangeul.lessons.count
    }

    private func countdownCard(_ examDate: Date) -> some View {
        let days = StudyGoal.daysUntil(examDate, from: .now)
        let sector = EPSSector(rawValue: sectorRaw) ?? .manufacturing
        return HStack(spacing: 16) {
            VStack(spacing: 0) {
                Text("\(days)")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text("kun").font(.caption).foregroundStyle(.secondary)
            }
            .frame(minWidth: 70)
            VStack(alignment: .leading, spacing: 4) {
                Text(days == 0 ? "Imtihon kuni!" : "Imtihongacha")
                    .font(.headline)
                Text(examDate, format: .dateTime.day().month(.wide).year())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Maqsad: \(sector.minimumScore)+ ball · \(sector.titleUz)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .cardStyle()
    }

    private var hangeulCard: some View {
        let done = hangeulCompleted.idSet.count
        let total = content.hangeul.lessons.count
        return Button {
            showHangeul = true
        } label: {
            HStack(spacing: 16) {
                Text("한")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(Color.orange.gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    Text(done == 0 ? "Alifbodan boshlang" : "Hangeul kursini davom ettiring")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("\(done) / \(total) dars · bepul")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    ProgressView(value: Double(done), total: Double(max(total, 1)))
                        .tint(.orange)
                }
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
            .cardStyle()
        }
        .buttonStyle(.plain)
    }

    private var lastExamText: String {
        guard let last = exams.first else { return "40 savol, 50 daq" }
        return "Oxirgi: \(last.scaledTo100.scoreText) ball"
    }

    private func pill(_ value: String, _ label: String, _ tint: Color) -> some View {
        HStack(spacing: 6) {
            Text(value).font(.headline.monospacedDigit())
            Text(label).font(.subheadline)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .foregroundStyle(tint)
        .background(tint.opacity(0.12), in: Capsule())
    }

    private func shortcut(_ title: String, subtitle: String, systemImage: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: systemImage)
                    .font(.title2)
                    .foregroundStyle(tint)
                Text(title).font(.headline).foregroundStyle(.primary)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            .cardStyle(padding: 14)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    TodayView()
        .environment(ContentStore())
        .environment(SpeechService())
        .environment(EntitlementStore())
        .modelContainer(PreviewData.container)
}
