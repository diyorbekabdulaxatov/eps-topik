import AVFoundation
import EPSCore
import Observation

/// Koreyscha talaffuz va tinglash savollari uchun qurilmadagi nutq sintezi (offline ishlaydi).
/// Keyinchalik tayyor m4a audio fayllar (Azure TTS) qo'shilganda, shu servis ularni birinchi navbatda ijro etadi.
@Observable
final class SpeechService: NSObject {
    private(set) var isSpeaking = false

    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()
    @ObservationIgnored private var lastUtterance: AVSpeechUtterance?
    @ObservationIgnored private let voices: [ScriptLine.Speaker: AVSpeechSynthesisVoice] = SpeechService.pickVoices()

    /// 0.3 (sekin) ... 0.55 (tez). Standart: imtihon tezligiga yaqin.
    static let defaultRate: Double = 0.45

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    var hasKoreanVoice: Bool { AVSpeechSynthesisVoice(language: "ko-KR") != nil }

    func speak(_ text: String, rate: Double = SpeechService.defaultRate) {
        play([ScriptLine(speaker: .narrator, text: text)], rate: rate)
    }

    func play(_ script: [ScriptLine], rate: Double = SpeechService.defaultRate) {
        stop()
        activateAudioSession()
        for (index, line) in script.enumerated() {
            let utterance = AVSpeechUtterance(string: line.text)
            utterance.voice = voices[line.speaker] ?? AVSpeechSynthesisVoice(language: "ko-KR")
            utterance.rate = Float(rate)
            utterance.pitchMultiplier = pitch(for: line.speaker)
            utterance.preUtteranceDelay = index == 0 ? 0.15 : 0
            utterance.postUtteranceDelay = 0.45
            synthesizer.speak(utterance)
            lastUtterance = utterance
        }
        isSpeaking = !script.isEmpty
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        lastUtterance = nil
        isSpeaking = false
    }

    private func activateAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
    }

    /// Agar qurilmada alohida erkak/ayol ovozi bo'lmasa, ovoz balandligi bilan farqlanadi.
    private func pitch(for speaker: ScriptLine.Speaker) -> Float {
        let man = voices[.man], woman = voices[.woman]
        let distinctVoices = man != nil && woman != nil && man?.identifier != woman?.identifier
        guard !distinctVoices else { return 1 }
        switch speaker {
        case .man: return 0.8
        case .woman: return 1.1
        case .narrator: return 1
        }
    }

    private static func pickVoices() -> [ScriptLine.Speaker: AVSpeechSynthesisVoice] {
        let korean = AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language == "ko-KR" }
            .sorted { $0.quality.rawValue > $1.quality.rawValue }
        let fallback = korean.first ?? AVSpeechSynthesisVoice(language: "ko-KR")
        let female = korean.first { $0.gender == .female } ?? fallback
        let male = korean.first { $0.gender == .male } ?? fallback
        var result: [ScriptLine.Speaker: AVSpeechSynthesisVoice] = [:]
        result[.narrator] = female
        result[.woman] = female
        result[.man] = male
        return result
    }
}

extension SpeechService: AVSpeechSynthesizerDelegate {
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { [weak self] in
            guard let self, utterance === self.lastUtterance else { return }
            self.isSpeaking = false
            self.lastUtterance = nil
        }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { [weak self] in
            guard let self, utterance === self.lastUtterance else { return }
            self.isSpeaking = false
        }
    }
}
