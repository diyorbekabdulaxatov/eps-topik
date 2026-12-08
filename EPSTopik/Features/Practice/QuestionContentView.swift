import EPSCore
import SwiftUI

/// Bitta savolni ko'rsatadi: ko'rsatma, rasm, matn, tinglash tugmasi va variantlar.
/// Mashq, imtihon va natijani ko'rib chiqishda qayta ishlatiladi.
struct QuestionContentView: View {
    let question: Question
    var number: Int?
    @Binding var selection: Int?
    /// To'g'ri/xato javobni va tushuntirishni ko'rsatish.
    var reveal: Bool = false
    /// Javobni o'zgartirib bo'lmaydi.
    var isLocked: Bool = false
    /// Tinglash uchun qolgan imkoniyat; `nil` = cheklanmagan.
    var playsRemaining: Int?
    var onPlay: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header

            if let image = question.image {
                Image(systemName: image)
                    .font(.system(size: 84))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color.accentColor)
                    .frame(maxWidth: .infinity, minHeight: 150)
                    .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
                    .accessibilityHidden(true)
            }

            if let passage = question.passage {
                Text(passage.underlinedMarkup)
                    .font(.title3)
                    .lineSpacing(6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(.separator), lineWidth: 1))
            }

            if let script = question.script {
                ListenButton(script: script, playsRemaining: playsRemaining, onPlay: onPlay)
                if reveal, let transcript = question.transcript {
                    Text(transcript)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                }
            }

            if let stem = question.stem {
                Text(stem)
                    .font(.title3.weight(.semibold))
            }

            choices

            if reveal {
                ExplanationCard(question: question, selection: selection)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                if let number {
                    Text("\(number)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(.white)
                        .frame(minWidth: 30, minHeight: 30)
                        .background(Circle().fill(sectionColor))
                }
                Text(question.instruction.ko)
                    .font(.headline)
            }
            Text(question.instruction.uz)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var choices: some View {
        let isPictureChoice = question.choices.allSatisfy { $0.image != nil }
        if isPictureChoice {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(question.choices.indices, id: \.self) { index in
                    choiceButton(index)
                }
            }
        } else {
            VStack(spacing: 10) {
                ForEach(question.choices.indices, id: \.self) { index in
                    choiceButton(index)
                }
            }
        }
    }

    private func choiceButton(_ index: Int) -> some View {
        let state = choiceState(index)
        let choice = question.choices[index]
        return Button {
            guard !isLocked else { return }
            selection = index
        } label: {
            Group {
                if let image = choice.image {
                    VStack(spacing: 8) {
                        Text(ChoiceMarker.symbol(index)).font(.headline)
                        Image(systemName: image)
                            .font(.system(size: 52))
                            .symbolRenderingMode(.hierarchical)
                            .frame(height: 64)
                    }
                    .frame(maxWidth: .infinity, minHeight: 120)
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(ChoiceMarker.symbol(index))
                            .font(.title3)
                        Text(choice.text ?? "")
                            .font(.title3)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        if let icon = state.icon {
                            Image(systemName: icon).foregroundStyle(state.tint)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                }
            }
            .padding(14)
            .foregroundStyle(.primary)
            .background(state.tint.opacity(state.fillOpacity), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(state.tint.opacity(state.strokeOpacity), lineWidth: state.isEmphasized ? 2 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("\(index + 1)-variant: \(choice.text ?? "rasm")"))
        .accessibilityAddTraits(selection == index ? .isSelected : [])
    }

    private struct ChoiceState {
        var tint: Color
        var fillOpacity: Double
        var strokeOpacity: Double
        var isEmphasized: Bool
        var icon: String?
    }

    private func choiceState(_ index: Int) -> ChoiceState {
        if reveal {
            if index == question.answer {
                return ChoiceState(tint: Theme.correct, fillOpacity: 0.15, strokeOpacity: 1, isEmphasized: true, icon: "checkmark.circle.fill")
            }
            if index == selection {
                return ChoiceState(tint: Theme.wrong, fillOpacity: 0.12, strokeOpacity: 1, isEmphasized: true, icon: "xmark.circle.fill")
            }
            return ChoiceState(tint: .secondary, fillOpacity: 0.04, strokeOpacity: 0.3, isEmphasized: false)
        }
        if index == selection {
            return ChoiceState(tint: .accentColor, fillOpacity: 0.14, strokeOpacity: 1, isEmphasized: true)
        }
        return ChoiceState(tint: .secondary, fillOpacity: 0.05, strokeOpacity: 0.3, isEmphasized: false)
    }

    private var sectionColor: Color {
        question.section == .reading ? Theme.reading : Theme.listening
    }
}

/// Tinglash tugmasi. Imtihon rejimida eshitish soni cheklanadi.
struct ListenButton: View {
    let script: [ScriptLine]
    var playsRemaining: Int?
    var onPlay: () -> Void = {}

    @Environment(SpeechService.self) private var speech
    @AppStorage(SettingsKey.speechRate) private var rate = SettingsDefault.speechRate

    private var isExhausted: Bool { (playsRemaining ?? 1) <= 0 }

    var body: some View {
        Button {
            if speech.isSpeaking {
                if playsRemaining == nil { speech.stop() }
                return
            }
            guard !isExhausted else { return }
            speech.play(script, rate: rate)
            onPlay()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: speech.isSpeaking ? "waveform" : "play.circle.fill")
                    .font(.title)
                    .symbolEffect(.variableColor.iterative, isActive: speech.isSpeaking)
                VStack(alignment: .leading, spacing: 2) {
                    Text(speech.isSpeaking ? "Ijro etilmoqda..." : "Tinglash")
                        .font(.headline)
                    if let playsRemaining {
                        Text(playsRemaining > 0 ? "Yana \(playsRemaining) marta eshitish mumkin" : "Audio ijro etib bo'lindi")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
            .padding(14)
            .foregroundStyle(isExhausted && !speech.isSpeaking ? Color.secondary : Theme.listening)
            .background(Theme.listening.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isExhausted && !speech.isSpeaking)
    }
}

struct ExplanationCard: View {
    let question: Question
    let selection: Int?

    var body: some View {
        let correct = question.isCorrect(selection)
        VStack(alignment: .leading, spacing: 8) {
            Label(
                correct ? "To'g'ri!" : (selection == nil ? "Javob berilmagan" : "Noto'g'ri"),
                systemImage: correct ? "checkmark.seal.fill" : "lightbulb.fill"
            )
            .font(.headline)
            .foregroundStyle(correct ? Theme.correct : Color.orange)
            if !correct {
                Text("To'g'ri javob: \(ChoiceMarker.symbol(question.answer)) \(question.choices[question.answer].text ?? "")")
                    .font(.subheadline.weight(.semibold))
            }
            Text(question.explanation)
                .font(.body)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.yellow.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }
}
