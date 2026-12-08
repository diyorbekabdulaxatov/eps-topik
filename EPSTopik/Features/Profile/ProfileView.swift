import EPSCore
import SwiftData
import SwiftUI

struct ProfileView: View {
    @Environment(\.modelContext) private var context
    @Environment(SpeechService.self) private var speech
    @Environment(EntitlementStore.self) private var entitlements
    @Query private var cards: [StudyCard]
    @Query private var activities: [DailyActivity]
    @Query private var attempts: [QuestionAttempt]

    @AppStorage(SettingsKey.newWordsPerDay) private var newPerDay = SettingsDefault.newWordsPerDay
    @AppStorage(SettingsKey.speechRate) private var speechRate = SettingsDefault.speechRate
    @AppStorage(SettingsKey.autoPlayAudio) private var autoPlay = SettingsDefault.autoPlayAudio
    @AppStorage(SettingsKey.sector) private var sectorRaw = SettingsDefault.sector
    @AppStorage(SettingsKey.examDate) private var examDateValue = 0.0
    @State private var confirmReset = false
    @State private var showPaywall = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if entitlements.isPremium {
                        Label("Premium faol", systemImage: "crown.fill")
                            .foregroundStyle(.orange)
                        Link("Obunani boshqarish", destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                    } else {
                        Button {
                            showPaywall = true
                        } label: {
                            Label("Premium'ga o'tish", systemImage: "crown.fill")
                        }
                        Button("Xaridlarni tiklash") {
                            Task { await entitlements.restorePurchases() }
                        }
                    }
                    #if DEBUG
                    Toggle("Premium (faqat test uchun)", isOn: Bindable(entitlements).debugPremium)
                    #endif
                }

                Section("Statistika") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatTile(value: "\(learnedWords)", title: "O'rganilgan so'z", systemImage: "character.book.closed.fill")
                        StatTile(value: "\(longestStreak)", title: "Eng uzun seriya", systemImage: "flame.fill", tint: .orange)
                        StatTile(value: "\(attempts.count)", title: "Javob berilgan savol", systemImage: "checkmark.circle.fill", tint: .teal)
                        StatTile(value: accuracyText, title: "To'g'ri javoblar", systemImage: "target", tint: .green)
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                Section("Maqsad") {
                    Picker("Soha", selection: $sectorRaw) {
                        ForEach(EPSSector.allCases) { sector in
                            Text(sector.titleUz).tag(sector.rawValue)
                        }
                    }
                    Toggle("Imtihon sanasi", isOn: Binding(
                        get: { examDateValue > 0 },
                        set: { examDateValue = $0 ? OnboardingView.defaultExamDate.timeIntervalSinceReferenceDate : 0 }
                    ))
                    if examDateValue > 0 {
                        DatePicker("Sana", selection: Binding(
                            get: { examDateValue.storedDate ?? .now },
                            set: { examDateValue = $0.timeIntervalSinceReferenceDate }
                        ), displayedComponents: .date)
                    }
                }

                Section {
                    Picker("Kuniga yangi so'z", selection: $newPerDay) {
                        ForEach([5, 10, 15, 20, 30], id: \.self) { Text("\($0) ta").tag($0) }
                    }
                    Toggle("So'zni avtomatik o'qish", isOn: $autoPlay)
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Nutq tezligi")
                            Spacer()
                            Button("Sinash") { speech.speak("안녕하세요. 만나서 반갑습니다.", rate: speechRate) }
                                .buttonStyle(.borderless)
                        }
                        Slider(value: $speechRate, in: 0.3...0.55) {
                            Text("Nutq tezligi")
                        } minimumValueLabel: {
                            Image(systemName: "tortoise.fill")
                        } maximumValueLabel: {
                            Image(systemName: "hare.fill")
                        }
                    }
                } header: {
                    Text("Sozlamalar")
                } footer: {
                    if !speech.hasKoreanVoice {
                        Text("Qurilmada koreys ovozi topilmadi. Sozlamalar → Qulayliklar → O'qib berish → Ovozlar bo'limidan koreys tilini yuklab oling.")
                    }
                }

                Section("Ilova haqida") {
                    LabeledContent("Versiya", value: appVersion)
                    Text("Bu ilova HRD Korea yoki boshqa davlat tashkilotlari bilan bog'liq emas. Savollar, tarjimalar va tushuntirishlar mustaqil tayyorlangan.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button("Barcha progressni o'chirish", role: .destructive) { confirmReset = true }
                }
            }
            .navigationTitle("Profil")
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .confirmationDialog("Barcha progress o'chirilsinmi?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("O'chirish", role: .destructive) {
                    StudyStore(context: context).resetAllProgress()
                }
            } message: {
                Text("So'zlar, xatolar daftari va imtihon natijalari o'chadi. Bu amalni qaytarib bo'lmaydi.")
            }
        }
    }

    private var learnedWords: Int {
        cards.filter { $0.kind == .word && $0.phase == .review }.count
    }

    private var longestStreak: Int {
        StreakCalculator.longestStreak(activeDays: StudyStore.activeDays(activities))
    }

    private var accuracyText: String {
        guard !attempts.isEmpty else { return "—" }
        let ratio = Double(attempts.filter(\.isCorrect).count) / Double(attempts.count)
        return ratio.formatted(.percent.precision(.fractionLength(0)))
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}

#Preview {
    ProfileView()
        .environment(SpeechService())
        .environment(EntitlementStore())
        .modelContainer(PreviewData.container)
}
