#!/usr/bin/env sh
# ============================================================
# English 1.0.3.0 — توقف پروژه (kiri compose down)
#   sh scripts/kiri/stop.sh   یا   npm run kiri:down
# ============================================================

set -e
cd "$(dirname "$0")/../.."

if command -v kiri >/dev/null 2>&1; then
  kiri compose down
elif command -v docker >/dev/null 2>&1; then
  docker --context kiri compose down
else
  echo "❌ kiri/docker پیدا نشد."
  exit 1
fi

echo "✅ سرویس learn-english متوقف شد."
echo "   (برای اجرای دوباره: sh scripts/kiri/start.sh)"
