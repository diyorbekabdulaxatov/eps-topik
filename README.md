# EPS-TOPIK tayyorgarlik ilovasi (iOS)

O'zbek tilida so'zlashuvchilar uchun EPS-TOPIK (Koreya ish imtihoni) tayyorgarlik ilovasi.
SwiftUI, iOS 17+. Keyinroq Android (Kotlin).

- Reja: https://claude.ai/artifact/XHxoU1pkxyaqAko1RPjVh4
- Manbalar va litsenziyalar: [resources/README.md](resources/README.md)

## Ishga tushirish

1. `EPSTopik.xcodeproj` ni Xcode 16 yoki yangisida oching.
2. **Signing & Capabilities** bo'limida o'z Team'ingizni tanlang (kerak bo'lsa Bundle ID'ni o'zgartiring).
3. iPhone simulyatorini tanlab, ⌘R bosing.

Testlar (mantiq va kontent tekshiruvi):

```bash
cd Packages/EPSCore && swift test
# yoki Xcode'da: ⌘U (EPSTopik sxemasi EPSCoreTests'ni ishga tushiradi)
```

## Tuzilma

| Papka | Nima bor |
| --- | --- |
| `EPSTopik/App` | Kirish nuqtasi, 5 ta tab (Bugun, Lug'at, Mashq, Imtihon, Profil) |
| `EPSTopik/Features` | Ekranlar: so'z kartochkalari, mashq, mock imtihon, natijalar, profil |
| `EPSTopik/Models` | SwiftData modellari: `StudyCard` (FSRS holati), `QuestionAttempt`, `ExamRecord`, `DailyActivity` |
| `EPSTopik/Services` | `ContentStore` (JSON), `StudyStore` (baholash, xatolar daftari), `SpeechService` (koreyscha nutq) |
| `Packages/EPSCore` | UI'siz mantiq: FSRS-5 algoritmi, takrorlash navbati, imtihon formati va ball, streak, ball bashorati. Unit testlar shu yerda |
| `Content` | `vocabulary.json`, `questions.json`. Platformaga bog'liq emas: Android ham shu fayllarni o'qiydi |

## Asosiy qarorlar

- **FSRS-5** (Anki'dagi zamonaviy algoritm) sof Swift'da yozilgan, tashqi paketsiz. Kotlin'ga bir xil ko'chiriladi.
- **Imtihon formati konfiguratsiyada** (`ExamFormat.epsTopik`: 20+20 savol, 2.5 ball, 50 daqiqa, audio 1 marta).
  Format o'zgarsa, faqat shu qiymatlar o'zgaradi.
- **Kontent ID'lari barqaror** (`v1.u01.w001`, `v1.r.001`): kontent yangilansa ham foydalanuvchi progressi saqlanadi.
- **Tinglash audiosi** hozircha qurilmadagi koreyscha nutq sintezi (offline, bepul) bilan o'qiladi.
  Keyingi bosqichda Azure Neural TTS bilan tayyorlangan m4a fayllar qo'shiladi.
- Barcha savollar va tarjimalar **o'zimiz yozgan**; rasmiy HRD Korea savollari nusxalanmaydi.

## Kontent formati

`Content/questions.json` dagi savol:

```json
{
  "id": "v1.l.010",
  "section": "listening",
  "type": "dialogue",
  "unitId": "u05",
  "instruction": { "ko": "듣고 질문에 알맞은 답을 고르십시오.", "uz": "Tinglang va savolga mos javobni tanlang." },
  "script": [ { "speaker": "man", "text": "어디에 가요?" }, { "speaker": "woman", "text": "약국에 가요." } ],
  "stem": "여자는 어디에 갑니까?",
  "choices": [ { "text": "약국" }, { "text": "병원" }, { "text": "시장" }, { "text": "은행" } ],
  "answer": 0,
  "explanation": "Ayol: \"약국에 가요\" — dorixonaga boryapman."
}
```

- `passage` — o'qish matni; `<...>` ichidagi so'z tagiga chizilgan bo'lib ko'rsatiladi.
- `image` — rasm o'rniga SF Symbol nomi (keyin haqiqiy illyustratsiyalar bilan almashtiriladi).
- Variant `text` yoki `image` dan bittasini oladi. `answer` — 0 dan boshlanadigan indeks.
- Kontent o'zgarganda `swift test` ID, javob indeksi, variantlar va bo'limlarni avtomatik tekshiradi.

## Keyingi qadamlar

- StoreKit 2 obuna (Premium) va paywall
- Onboarding (maqsad sana, soha, daraja testi) va Hangeul kursi
- Kontentni kengaytirish: ~2 000 so'z (NIKL ro'yxati asosida), ~600 savol, Azure TTS audio
- iCloud sinxronlash, eslatmalar, widget
