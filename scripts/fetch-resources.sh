#!/usr/bin/env bash
# Manbalarni yuklab olish. Mac'da repo ildizidan ishga tushiring:
#   bash scripts/fetch-resources.sh
#
# resources/official/  -> HRD Korea materiallari ("All rights reserved").
#                         .gitignore'da: repoga QO'SHILMAYDI, ilovaga QO'YILMAYDI.
#                         Faqat jamoa ichida o'rganish va kontent rejalash uchun.
# resources/open/      -> Ochiq litsenziyali ma'lumotlar (KOGL 1-tur). Repoga qo'shish mumkin.
set -u
cd "$(dirname "$0")/../resources" || exit 1

ok=0; fail=0
get() {
  local dest="$1" url="$2"
  if [ -s "$dest" ]; then echo "bor:    $dest"; return; fi
  mkdir -p "$(dirname "$dest")"
  if curl -fsSL --retry 2 --max-time 600 -o "$dest.part" "$url"; then
    mv "$dest.part" "$dest"; echo "yuklandi: $dest"; ok=$((ok+1))
  else
    rm -f "$dest.part"; echo "XATO:   $dest  <- $url"; fail=$((fail+1))
  fi
}

# --- Ochiq: Milliy koreys tili instituti (NIKL), 5 965 so'zlik o'quv lug'ati, KOGL 1-tur ---
get "open/nikl-learner-vocabulary-2003.txt" "https://www.korean.go.kr/common/download.do?file_path=etcData&c_file_name=b73a8438-4713-4436-8481-ec26fd0dce2a_0.txt&o_file_name=%ED%95%9C%EA%B5%AD%EC%96%B4%20%ED%95%99%EC%8A%B5%EC%9A%A9%20%EC%96%B4%ED%9C%98%20%EB%AA%A9%EB%A1%9D.txt"

# --- Rasmiy: HRD Korea (EPS-TOPIK) ---
get "official/textbook/new-1-daily.zip" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/EPS-TOPIK_textbook1.zip"
get "official/textbook/new-2-workplace.zip" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/EPS-TOPIK_textbook2.zip"
get "official/textbook/new-1-listening.zip" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/EPS-TOPIK_textbook1_listen.zip"
get "official/textbook/new-2-listening.zip" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/EPS-TOPIK_textbook2_listen.zip"
get "official/textbook/old-mp3-1.zip" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/Textbook%20for%20EPS-TOPIK%20mp3(1).zip"
get "official/textbook/old-mp3-2.zip" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/Textbook%20for%20EPS-TOPIK%20mp3(2).zip"
get "official/open-test/reading-20-questions.hwp" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/1.%20%EC%9D%BD%EA%B8%B0_%EA%B3%B5%EA%B0%9C%20%EB%AC%B8%ED%95%AD_20%EB%AC%B8%ED%95%AD.hwp"
get "official/open-test/reading-20-answers.hwp" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/2.%20%EA%B3%B5%EA%B0%9C%20%EB%AC%B8%ED%95%AD%20%EC%9D%BD%EA%B8%B0%20%EC%A0%95%EB%8B%B5.hwp"
get "official/open-test/reading-daily10-questions.hwp" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/1.%20%EA%B3%B5%EA%B0%9C%EB%AC%B8%ED%95%AD(%EC%9D%BC%EC%83%81%EC%83%9D%ED%99%9C%2010%EB%AC%B8%ED%95%AD)%20%EC%9D%BD%EA%B8%B0.hwp"
get "official/open-test/reading-daily10-answers.hwp" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/2.%20%EA%B3%B5%EA%B0%9C%EB%AC%B8%ED%95%AD(%EC%9D%BC%EC%83%81%EC%83%9D%ED%99%9C%2010%EB%AC%B8%ED%95%AD)%20%EC%9D%BD%EA%B8%B0%20%EC%A0%95%EB%8B%B5.hwp"
get "official/open-test/listening-20-questions.hwp" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/3.%20%EB%93%A3%EA%B8%B0_%EA%B3%B5%EA%B0%9C%20%EB%AC%B8%ED%95%AD_20%EB%AC%B8%ED%95%AD.hwp"
get "official/open-test/listening-20-answers-scripts.hwp" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/4.%20%EA%B3%B5%EA%B0%9C%20%EB%AC%B8%ED%95%AD%20%EB%93%A3%EA%B8%B0%20%EC%A0%95%EB%8B%B5%EA%B3%BC%20%EC%A7%80%EB%AC%B8.hwp"
get "official/open-test/listening-daily10-questions.hwp" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/3.%20%EA%B3%B5%EA%B0%9C%EB%AC%B8%ED%95%AD(%EC%9D%BC%EC%83%81%EC%83%9D%ED%99%9C%2010%EB%AC%B8%ED%95%AD)%20%EB%93%A3%EA%B8%B0.hwp"
get "official/open-test/listening-daily10-answers-scripts.hwp" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/4.%20%EA%B3%B5%EA%B0%9C%EB%AC%B8%ED%95%AD(%EC%9D%BC%EC%83%81%EC%83%9D%ED%99%9C%2010%EB%AC%B8%ED%95%AD)%20%EB%93%A3%EA%B8%B0%20%EC%A0%95%EB%8B%B5%EA%B3%BC%20%EC%A7%80%EB%AC%B8.hwp"
get "official/open-test/listening-20-audio.zip" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/%EB%93%A3%EA%B8%B0%EB%AC%B8%EC%A0%9C%20%EC%98%A4%EB%94%94%EC%98%A4%20%ED%8C%8C%EC%9D%BC.zip"
get "official/open-test/listening-daily10-audio.zip" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/5.%20%EA%B3%B5%EA%B0%9C%EB%AC%B8%ED%95%AD(%EC%9D%BC%EC%83%81%EC%83%9D%ED%99%9C%2010%EB%AC%B8%ED%95%AD)%20%EB%93%A3%EA%B8%B0%EC%9D%8C%EC%9B%90%20%ED%8C%8C%EC%9D%BC.zip"
get "official/self-study/self-study-1-english.pdf" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/ebook_pdf/1.%20%EC%9E%90%EA%B0%80%ED%95%99%EC%8A%B5%EC%9A%A9_%ED%91%9C%EC%A4%80%ED%95%9C%EA%B5%AD%EC%96%B41_%EC%98%81%EC%96%B4%EA%B6%8C_%EB%82%B4%EC%A7%80.pdf"
get "official/self-study/self-study-2-english.pdf" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/ebook_pdf/1.%20%EC%9E%90%EA%B0%80%ED%95%99%EC%8A%B5%EC%9A%A9_%ED%91%9C%EC%A4%80%ED%95%9C%EA%B5%AD%EC%96%B42_%EC%98%81%EC%96%B4%EA%B6%8C_%EB%82%B4%EC%A7%80.pdf"
get "official/skill-test/skill-guidebook-uzbekistan.zip" "https://epstopik.hrdkorea.or.kr/epstopik/eps_klt/skill/%5BUZBEKISTAN%5D%20%EC%99%B8%EA%B5%AD%EC%9D%B8%EB%A0%A5%20%EC%84%A0%EB%B0%9C%ED%8F%AC%EC%9D%B8%ED%8A%B8%EC%A0%9C%20%EA%B8%B0%EB%8A%A5%EC%8B%9C%ED%97%98%20%EA%B0%80%EC%9D%B4%EB%93%9C%EB%B6%81.zip"
# NIKL fayli EUC-KR kodlashda bo'lishi mumkin: UTF-8 nusxa yaratamiz.
if [ -s open/nikl-learner-vocabulary-2003.txt ] && ! [ -s open/nikl-learner-vocabulary-2003.utf8.txt ]; then
  iconv -f CP949 -t UTF-8 open/nikl-learner-vocabulary-2003.txt > open/nikl-learner-vocabulary-2003.utf8.txt 2>/dev/null \
    || cp open/nikl-learner-vocabulary-2003.txt open/nikl-learner-vocabulary-2003.utf8.txt
fi

echo
echo "Tayyor: $ok ta yuklandi, $fail ta xato."
