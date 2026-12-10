#!/usr/bin/env sh
# ============================================================
# English 1.0.3.0 — لینک عمومی رایگان برای سایت لوکال
#   sh scripts/kiri/share.sh   یا   npm run kiri:share
#
# kiri پورت 3000 را با یک URL عمومی روی اینترنت می‌گذارد —
# برای نشاندن سایت به دوستان/کارفرما بدون استقرار واقعی.
# (kiri share آدرس را چاپ می‌کند؛ Ctrl+C = قطع لینک)
# ============================================================

set -e

if ! command -v kiri >/dev/null 2>&1; then
  echo "❌ kiri پیدا نشد — از https://runkiri.com/releases نصب کنید."
  exit 1
fi

echo "🔗 اشتراک‌گذاری http://localhost:3000 روی اینترنت..."
echo "   (با Ctrl+C لینک قطع می‌شود)"
kiri share 3000
