import EPSCore
import SwiftUI

/// Koreyscha matnni talaffuz qiladigan kichik tugma.
struct SpeakButton: View {
    let text: String
    var font: Font = .title3
    @Environment(SpeechService.self) private var speech
    @AppStorage(SettingsKey.speechRate) private var rate = SettingsDefault.speechRate

    var body: some View {
        Button {
            speech.speak(text, rate: rate)
        } label: {
            Image(systemName: "speaker.wave.2.fill")
                .font(font)
                .padding(8)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("Talaffuzni eshitish")
    }
}

/// Raqamli statistika plitkasi.
struct StatTile: View {
    let value: String
    let title: LocalizedStringKey
    var systemImage: String
    var tint: Color = .accentColor

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(tint)
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .cardStyle(padding: 14)
        .accessibilityElement(children: .combine)
    }
}

/// Imtihondagidek ①②③④ belgilari.
enum ChoiceMarker {
    static func symbol(_ index: Int) -> String {
        let markers = ["①", "②", "③", "④", "⑤"]
        return markers.indices.contains(index) ? markers[index] : "\(index + 1)."
    }
}

extension String {
    /// `<...>` ichidagi qismni tagiga chizilgan qilib ko'rsatadi (imtihondagi "밑줄 친 부분").
    var underlinedMarkup: AttributedString {
        var result = AttributedString()
        var rest = Substring(self)
        while let open = rest.firstIndex(of: "<"), let close = rest[open...].firstIndex(of: ">") {
            result += AttributedString(String(rest[..<open]))
            var marked = AttributedString(String(rest[rest.index(after: open)..<close]))
            marked.underlineStyle = .single
            marked.inlinePresentationIntent = .stronglyEmphasized
            result += marked
            rest = rest[rest.index(after: close)...]
        }
        result += AttributedString(String(rest))
        return result
    }
}

extension TimeInterval {
    /// Takrorlash tugmalari uchun qisqa yozuv: "1 daq", "3 soat", "4 kun", "2 oy".
    var shortIntervalText: String {
        let minutes = self / 60
        if minutes < 60 { return "\(max(1, Int(minutes.rounded()))) daq" }
        let hours = minutes / 60
        if hours < 24 { return "\(Int(hours.rounded())) soat" }
        let days = hours / 24
        if days < 30 { return "\(Int(days.rounded())) kun" }
        if days < 365 { return "\(Int((days / 30).rounded())) oy" }
        return String(format: "%.1f yil", days / 365)
    }
}

extension Double {
    /// 72.5 -> "72.5", 70.0 -> "70".
    var scoreText: String {
        truncatingRemainder(dividingBy: 1) == 0 ? String(Int(self)) : String(format: "%.1f", self)
    }
}
