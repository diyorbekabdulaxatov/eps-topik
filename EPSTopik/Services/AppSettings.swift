import Foundation

/// `@AppStorage` kalitlari.
enum SettingsKey {
    static let newWordsPerDay = "settings.newWordsPerDay"
    static let speechRate = "settings.speechRate"
    static let autoPlayAudio = "settings.autoPlayAudio"
}

enum SettingsDefault {
    static let newWordsPerDay = 10
    static let speechRate = SpeechService.defaultRate
    static let autoPlayAudio = true
}
