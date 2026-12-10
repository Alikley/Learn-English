#!/usr/bin/env sh
# ============================================================
# English 1.0.3.0 — بالا آوردن پروژه با kiri
#
#   sh scripts/kiri/start.sh
#   یا: npm run kiri:up
#
# اگر kiri نصب نبود ولی Docker Desktop بود، همان مسیر docker
# استفاده می‌شود (برای سازگاری). اگر هیچ‌کدام نبود، پیام نصب
# kiri چاپ می‌شود.
# ============================================================

set -e
cd "$(dirname "$0")/../.."

# پیدا کردن موتور اجرا: kiri یا docker --context kiri
if command -v kiri >/dev/null 2>&1; then
  ENGINE="kiri"
  RUN="kiri"
elif command -v docker >/dev/null 2>&1; then
  ENGINE="docker (context kiri)"
  RUN="docker --context kiri"
else
  echo "❌ نه kiri پیدا شد و نه docker."
  echo "   kiri را از https://runkiri.com/releases نصب کنید"
  echo "   (macOS: brew install libracoder/kiri/kiri)"
  echo "   (Linux: .deb/.rpm از صفحهٔ Releases)"
  echo "   بعد: kiri setup   و سپس همین اسکریپت را دوباره بزنید."
  exit 1
fi

echo "▶ موتور اجرا: $ENGINE"
echo "▶ بیلد و اجرا (اولین بار چند دقیقه طول می‌کشد)..."

$RUN compose up -d --build

echo
echo "✅ Flex English بالا آمد:"
echo "   • لوکال:            http://localhost:3000"
echo "   • دامنهٔ محلی kiri:   http://app.learn-english.kiri.local"
echo "     (HTTPS خودکار kiri: https://app.learn-english.kiri.local)"
echo "   • سلامت اپ:          http://localhost:3000/api/uptime/health"
echo
echo "🔗 لینک عمومی رایگان برای اشتراک با دیگران:"
echo "     sh scripts/kiri/share.sh    (یا: kiri share 3000)"
echo
echo "🛑 توقف:   sh scripts/kiri/stop.sh"
echo "📜 لاگ‌ها:  $RUN logs -f learn-english"
