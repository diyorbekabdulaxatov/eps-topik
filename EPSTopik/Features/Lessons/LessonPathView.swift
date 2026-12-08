import EPSCore
import SwiftData
import SwiftUI

/// Darslar yo'li: Hangeul → 1-dars → 2-dars ... Har bir dars oldingisi o'tilgach ochiladi.
struct LessonPathView: View {
    @Environment(ContentStore.self) private var content
    @Environment(EntitlementStore.self) private var entitlements
    @Query private var progress: [LessonProgress]
    @AppStorage(SettingsKey.hangeulCompleted) private var hangeulCompleted = ""

    @State private var activeLesson: Lesson?
    @State private var paywallReason: String?
    @State private var lockedMessage: String?
    @State private var showHangeul = false

    private var starsById: [String: Int] {
        Dictionary(progress.map { ($0.lessonId, $0.stars) }, uniquingKeysWith: max)
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 8) {
                        summaryHeader
                        hangeulNode
                        ForEach(Array(content.lessons.lessons.enumerated()), id: \.element.id) { index, lesson in
                            node(for: lesson, index: index)
                                .id(lesson.id)
                        }
                        Text("Yangi darslar tez orada qo'shiladi")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 24)
                    }
                    .padding()
                }
                .onAppear {
                    if let current = currentLesson {
                        proxy.scrollTo(current.id, anchor: .center)
                    }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Darslar")
            .navigationDestination(item: $activeLesson) { lesson in
                LessonFlowView(lesson: lesson) { next in
                    open(next)
                }
                .id(lesson.id)
            }
            .navigationDestination(isPresented: $showHangeul) {
                HangeulCourseView()
            }
            .sheet(isPresented: Binding(get: { paywallReason != nil }, set: { if !$0 { paywallReason = nil } })) {
                PaywallView(reason: paywallReason)
            }
            .alert("Dars hali yopiq", isPresented: Binding(get: { lockedMessage != nil }, set: { if !$0 { lockedMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(lockedMessage ?? "")
            }
        }
    }

    // MARK: Holat

    enum NodeState {
        case completed(stars: Int)
        case current
        case locked
        case premium
    }

    private var currentLesson: Lesson? {
        content.lessons.lessons.first { (starsById[$0.id] ?? 0) == 0 }
    }

    private func state(of lesson: Lesson) -> NodeState {
        let stars = starsById[lesson.id] ?? 0
        if stars > 0 { return .completed(stars: stars) }
        if AccessPolicy.standard.isLessonLocked(number: lesson.number, isPremium: entitlements.isPremium) {
            return .premium
        }
        return LessonScoring.isUnlocked(lesson, starsByLessonId: starsById, in: content.lessons) ? .current : .locked
    }

    /// Dars ochiq bo'lsa ochadi, bo'lmasa sababini ko'rsatadi.
    private func open(_ lesson: Lesson) {
        switch state(of: lesson) {
        case .premium:
            paywallReason = "\(lesson.number)-darsdan boshlab barcha darslar Premium'da. 7 kun bepul sinab ko'ring."
        case .locked:
            let previous = content.lessons.lessons.last { $0.number < lesson.number }
            lockedMessage = "Avval \(previous?.number ?? 1)-darsni kamida 1 yulduz bilan tugating."
        case .completed, .current:
            activeLesson = lesson
        }
    }

    // MARK: Ko'rinish

    private var summaryHeader: some View {
        let totalStars = starsById.values.reduce(0, +)
        let maxStars = content.lessons.lessons.count * 3
        let completed = starsById.values.filter { $0 > 0 }.count
        return HStack(spacing: 12) {
            StatTile(value: "\(completed)/\(content.lessons.lessons.count)", title: "O'tilgan dars", systemImage: "map.fill")
            StatTile(value: "\(totalStars)/\(maxStars)", title: "Yulduzlar", systemImage: "star.fill", tint: .yellow)
        }
        .padding(.bottom, 8)
    }

    private var hangeulNode: some View {
        let done = hangeulCompleted.idSet.count
        let total = content.hangeul.lessons.count
        return Button {
            showHangeul = true
        } label: {
            HStack(spacing: 14) {
                Text("한")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(Color.orange.gradient, in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text("Alifbo (Hangeul)").font(.headline).foregroundStyle(.primary)
                    Text(done >= total ? "Tugatildi" : "\(done) / \(total) dars · bepul")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if done >= total {
                    Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Theme.correct)
                } else {
                    Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                }
            }
            .cardStyle()
        }
        .buttonStyle(.plain)
        .padding(.bottom, 12)
    }

    private func node(for lesson: Lesson, index: Int) -> some View {
        let nodeState = state(of: lesson)
        let offset = sin(Double(index) * 0.9) * 80
        return Button {
            open(lesson)
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(fill(for: nodeState))
                        .frame(width: 76, height: 76)
                        .shadow(color: .black.opacity(0.12), radius: 0, y: 5)
                    icon(for: nodeState, lesson: lesson)
                }
                .overlay(alignment: .top) {
                    if case .current = nodeState {
                        Text("BOSHLASH")
                            .font(.caption2.weight(.heavy))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .foregroundStyle(Color.accentColor)
                            .background(.background, in: Capsule())
                            .overlay(Capsule().strokeBorder(Color.accentColor.opacity(0.3)))
                            .offset(y: -30)
                    }
                }
                Text(lesson.titleUz)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                starsRow(nodeState)
            }
            .frame(width: 160)
            .padding(.vertical, 10)
        }
        .buttonStyle(.plain)
        .offset(x: offset)
        .accessibilityLabel(Text("\(lesson.number)-dars: \(lesson.titleUz)"))
    }

    @ViewBuilder
    private func icon(for state: NodeState, lesson: Lesson) -> some View {
        switch state {
        case .completed:
            Image(systemName: "checkmark").font(.title.bold()).foregroundStyle(.white)
        case .current:
            Text("\(lesson.number)").font(.title.bold()).foregroundStyle(.white)
        case .locked:
            Image(systemName: "lock.fill").font(.title2).foregroundStyle(.secondary)
        case .premium:
            Image(systemName: "crown.fill").font(.title2).foregroundStyle(.white)
        }
    }

    private func fill(for state: NodeState) -> AnyShapeStyle {
        switch state {
        case .completed: AnyShapeStyle(Theme.correct.gradient)
        case .current: AnyShapeStyle(Color.accentColor.gradient)
        case .locked: AnyShapeStyle(Color(.systemGray5))
        case .premium: AnyShapeStyle(Color.orange.gradient)
        }
    }

    @ViewBuilder
    private func starsRow(_ state: NodeState) -> some View {
        if case .completed(let stars) = state {
            HStack(spacing: 2) {
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: i < stars ? "star.fill" : "star")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                }
            }
        } else if case .premium = state {
            Text("Premium").font(.caption2.weight(.bold)).foregroundStyle(.orange)
        }
    }
}

#Preview {
    LessonPathView()
        .environment(ContentStore())
        .environment(SpeechService())
        .environment(EntitlementStore())
        .modelContainer(PreviewData.container)
}
