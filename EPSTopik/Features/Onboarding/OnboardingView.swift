import EPSCore
import SwiftUI

/// Birinchi ochilishda: soha, alifbo darajasi, imtihon sanasi -> shaxsiy kunlik reja.
struct OnboardingView: View {
    var onFinish: () -> Void

    @Environment(ContentStore.self) private var content
    @AppStorage(SettingsKey.sector) private var sectorRaw = SettingsDefault.sector
    @AppStorage(SettingsKey.examDate) private var examDateValue = 0.0
    @AppStorage(SettingsKey.knowsHangeul) private var knowsHangeul = false
    @AppStorage(SettingsKey.newWordsPerDay) private var newPerDay = SettingsDefault.newWordsPerDay

    @State private var step: Step = .welcome
    @State private var examDate = OnboardingView.defaultExamDate
    @State private var hasExamDate = true
    @State private var hangeulLevel: HangeulLevel?

    enum Step: Int, CaseIterable {
        case welcome, sector, hangeul, date, plan
    }

    enum HangeulLevel: CaseIterable {
        case beginner, basic, fluent

        var title: String {
            switch self {
            case .beginner: "Yo'q, noldan boshlayman"
            case .basic: "Biroz bilaman"
            case .fluent: "Ha, bemalol o'qiyman"
            }
        }
    }

    /// 2027 yil imtihoni sanasi hali e'lon qilinmagan; taxminan aprel o'rtasi.
    static var defaultExamDate: Date {
        let calendar = Calendar.current
        let now = Date()
        var year = calendar.component(.year, from: now)
        if let thisYear = calendar.date(from: DateComponents(year: year, month: 4, day: 15)), thisYear < now {
            year += 1
        }
        return calendar.date(from: DateComponents(year: year, month: 4, day: 15)) ?? now
    }

    private var sector: EPSSector { EPSSector(rawValue: sectorRaw) ?? .manufacturing }

    var body: some View {
        VStack(spacing: 0) {
            if step != .welcome {
                ProgressView(value: Double(step.rawValue), total: Double(Step.allCases.count - 1))
                    .padding(.horizontal)
                    .padding(.top, 12)
            }
            ScrollView {
                Group {
                    switch step {
                    case .welcome: welcome
                    case .sector: sectorStep
                    case .hangeul: hangeulStep
                    case .date: dateStep
                    case .plan: planStep
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity))
                .id(step)
            }
            .scrollBounceBehavior(.basedOnSize)
            bottomBar
        }
        .background(Color(.systemGroupedBackground))
    }

    // MARK: Qadamlar

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 28) {
            Image(systemName: "graduationcap.fill")
                .font(.system(size: 64))
                .foregroundStyle(Color.accentColor)
                .padding(.top, 40)
            VStack(alignment: .leading, spacing: 10) {
                Text("EPS-TOPIK'ga o'zbek tilida tayyorlaning")
                    .font(.largeTitle.bold())
                Text("Har kuni 15 daqiqa — imtihonga qadar aniq reja bilan.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 18) {
                feature("rectangle.stack.fill", "Aqlli takrorlash", "So'zlarni unutishdan oldin eslatadi")
                feature("headphones", "O'qish va tinglash", "Imtihondagi savol turlari, o'zbekcha tushuntirish bilan")
                feature("timer", "Haqiqiy imtihon simulyatsiyasi", "40 savol, 50 daqiqa, 100 ballik natija")
            }
        }
    }

    private var sectorStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            title("Qaysi sohada ishlamoqchisiz?", "Minimal ball chegarasi sohaga qarab farq qiladi.")
            VStack(spacing: 10) {
                ForEach(EPSSector.allCases) { option in
                    optionRow(option.titleUz, systemImage: option.symbol, isSelected: option == sector) {
                        sectorRaw = option.rawValue
                    }
                }
            }
        }
    }

    private var hangeulStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            title("Koreys alifbosini (Hangeul) bilasizmi?", "Bilmasangiz, alifbo kursidan boshlaymiz — u bepul.")
            VStack(spacing: 10) {
                ForEach(HangeulLevel.allCases, id: \.self) { level in
                    optionRow(level.title, systemImage: level == .beginner ? "textformat.abc" : "character.textbox", isSelected: level == hangeulLevel) {
                        hangeulLevel = level
                    }
                }
            }
        }
    }

    private var dateStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            title("Imtihon qachon?", "Taxminiy sana yetarli, keyin Profil bo'limida o'zgartirasiz.")
            Toggle("Sanani hali bilmayman", isOn: Binding(get: { !hasExamDate }, set: { hasExamDate = !$0 }))
                .padding()
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
            if hasExamDate {
                DatePicker("Imtihon sanasi", selection: $examDate, in: Date()..., displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .padding(8)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
            }
        }
    }

    private var planStep: some View {
        let days = hasExamDate ? StudyGoal.daysUntil(examDate, from: .now) : nil
        let pace = recommendedPace(daysLeft: days)
        return VStack(alignment: .leading, spacing: 20) {
            title("Shaxsiy rejangiz tayyor", nil)
            VStack(spacing: 12) {
                planRow("calendar", days.map { "Imtihongacha \($0) kun" } ?? "Imtihon sanasi belgilanmagan")
                planRow("target", "Maqsad: kamida \(sector.minimumScore) ball (\(sector.titleUz)), undan yuqori — yaxshiroq")
                planRow("map.fill", "Darslar yo'li: so'zlar, grammatika, dialog va mashq")
                planRow("rectangle.stack.fill", "Kuniga \(pace) ta yangi so'z + takrorlash")
                if let hangeulLevel, hangeulLevel != .fluent {
                    planRow("textformat", "Avval Hangeul alifbo kursi (7 dars)")
                }
                planRow("timer", "Har hafta bitta mock imtihon")
            }
        }
    }

    // MARK: Pastki panel

    private var bottomBar: some View {
        HStack(spacing: 12) {
            if step != .welcome {
                Button {
                    move(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .frame(width: 50, height: 50)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Orqaga")
            }
            Button(step == .plan ? "Boshlash" : "Davom etish") {
                if step == .plan { finish() } else { move(by: 1) }
            }
            .buttonStyle(.primary)
            .disabled(step == .hangeul && hangeulLevel == nil)
        }
        .padding()
    }

    private func move(by offset: Int) {
        guard let next = Step(rawValue: step.rawValue + offset) else { return }
        withAnimation(.snappy) { step = next }
    }

    private func finish() {
        examDateValue = hasExamDate ? examDate.timeIntervalSinceReferenceDate : 0
        knowsHangeul = hangeulLevel == .fluent
        newPerDay = recommendedPace(daysLeft: hasExamDate ? StudyGoal.daysUntil(examDate, from: .now) : nil)
        onFinish()
    }

    private func recommendedPace(daysLeft: Int?) -> Int {
        guard let daysLeft else { return SettingsDefault.newWordsPerDay }
        return StudyGoal.recommendedNewWordsPerDay(remainingWords: content.vocabulary.allWords.count, daysLeft: daysLeft)
    }

    // MARK: Komponentlar

    private func title(_ text: String, _ subtitle: String?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text).font(.title.bold())
            if let subtitle {
                Text(subtitle).font(.body).foregroundStyle(.secondary)
            }
        }
    }

    private func feature(_ icon: String, _ title: String, _ subtitle: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(Color.accentColor)
                .frame(width: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }

    private func optionRow(_ title: String, systemImage: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: systemImage)
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 32)
                Text(title).font(.headline).foregroundStyle(.primary)
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func planRow(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: 32)
            Text(text).font(.body)
            Spacer(minLength: 0)
        }
        .cardStyle(padding: 14)
    }
}

#Preview {
    OnboardingView(onFinish: {})
        .environment(ContentStore())
}
