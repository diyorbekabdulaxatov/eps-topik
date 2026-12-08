# EPS-TOPIK tayyorgarlik ilovasi (iOS)

O'zbek tilida so'zlashuvchilar uchun EPS-TOPIK (Koreya ish imtihoni) tayyorgarlik ilovasi.
SwiftUI, iOS 17+. Keyinroq Android (Kotlin).

- Reja: https://claude.ai/artifact/XHxoU1pkxyaqAko1RPjVh4
- Manbalar va litsenziyalar: [resources/README.md](resources/README.md)

## Ishga tushirish

1. `EPSTopik.xcodeproj` ni Xcode 16 yoki yangisida oching.
2. **Signing & Capabilities** bo'limida o'z Team'ingizni tanlang (kerak bo'lsa Bundle ID'ni o'zgartiring).
3. iPhone simulyatorini tanlab, ⌘R bosing.

Obunani (Premium) simulyatorda sinash: **Product → Scheme → Edit Scheme → Run → Options → StoreKit Configuration**
da `StoreKit/Products.storekit` faylini tanlang. Debug build'da Profil bo'limida "Premium (faqat test uchun)" tugmasi ham bor.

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
| `Content` | `vocabulary.json` (15 mavzu, 180 so'z), `questions.json` (60 savol), `hangeul.json` (7 dars), `lessons.json` (15 dars: grammatika + dialog). Platformaga bog'liq emas: Android ham shu fayllarni o'qiydi |
| `StoreKit` | Lokal sinov uchun obuna mahsulotlari (1 oy / 3 oy / 1 yil) |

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

## Bepul va Premium

| | Bepul | Premium |
| --- | --- | --- |
| Hangeul kursi | to'liq | to'liq |
| Darslar va lug'at | dastlabki 3 dars / mavzu | hammasi (15+) |
| Ball bashorati | oraliq (masalan 50–60) | aniq ball + zaif mavzular |
| Mashq | kuniga 20 savol | cheksiz |
| Mock imtihon | 1 ta | cheksiz |

Chegaralar `EPSCore/StudyGoal.swift` dagi `AccessPolicy` da. Obuna mahsulotlari (`uz.epstopik.app.premium.*`)
App Store Connect'da ham xuddi shu ID'lar bilan yaratilishi kerak.

## App Store'dan oldin

- App Store Connect: obuna guruhi "Premium" va 3 ta mahsulot, 7 kunlik bepul sinov
- `PRIVACY.md` ni ochiq sahifaga joylash (`AppLinks.privacyPolicy`)
- Bundle ID va Team

## Keyingi qadamlar

- Kontentni kengaytirish: ~2 000 so'z (NIKL ro'yxati asosida), ~600 savol, Azure TTS audio
- Daraja testi, eslatmalar (push), widget, iCloud sinxronlash
