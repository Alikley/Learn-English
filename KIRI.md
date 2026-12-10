# 🐟 Kiri — اجرای Flex English بدون Docker Desktop

> نسخهٔ **English-1.0.3.0** — بازسازی پروژه برای اجرا با [kiri](https://github.com/libracoder/kiri) به‌جای Docker

---

## kiri چیست و چرا؟

**kiri** (ساخت [libracoder](https://github.com/libracoder/kiri)) یک «کانتینر ران‌تایم» سبک و سریع است که جای Docker Desktop را می‌گیرد:

| Docker Desktop | kiri |
|---|---|
| شروع کُند، مصرف بالای رم در حالت بی‌کاری | شروع ~۰.۱۵ ثانیه، دیمن ~۱۵MB، خواب خودکار بعد ۶۰ ثانیه |
| نصب سنگین | یک `.msi` / `.dmg` / `.deb` کوچک |
| دامنهٔ لوکال ندارد | دامنهٔ خودکار: `http://<service>.<project>.kiri.local` |
| اشتراک عمومی پولی/سخت | `kiri share 3000` → لینک عمومی رایگان |

نکتهٔ مهم: kiri با **همان Docker Engine API** کار می‌کند — یعنی Dockerfile و compose و buildx و `docker` CLI همه مثل قبل کار می‌کنند، فقط روی موتور سبکِ kiri. کد شما هیچ تغییری نمی‌خواهد؛ فقط «موتورِ اجرا» عوض می‌شود.

- وب‌سایت: <https://runkiri.com> — مستندات: <https://docs.runkiri.com>
- مخزن: <https://github.com/libracoder/kiri> (Apache-2.0، زبان Rust)

---

## ۱) نصب kiri (فقط یک بار)

| سیستم | نصب |
|---|---|
| **ویندوز ۱۰/۱۱** (با WSL2) | `.msi` از [runkiri.com/releases](https://runkiri.com/releases/) |
| **مک** (Apple Silicon / Intel) | `brew install --cask libracoder/kiri/kiri` (اپ) یا `brew install libracoder/kiri/kiri` (CLI) |
| **لینوکس** | `.deb` / `.rpm` از Releases |

بعد از نصب، kiri بار اول خودش را setup می‌کند و یک Docker context به نام `kiri` می‌سازد.

اگر قبلاً Docker Desktop داشتید و می‌خواهید ایمیج‌ها/کانتینرهایتان بیاید:
```bash
kiri import
```

بررسی سلامت:
```bash
docker --context kiri run --rm alpine echo hello
# یا فقط: kiri run --rm alpine echo hello
```

---

## ۲) اجرای Flex English روی kiri (سه راه)

### راه ۱ — compose (پیشنهادی؛ یک دستور برای همه‌چیز)

در ریشهٔ پروژه (همین پوشه‌ای که این فایل در آن است):

```bash
kiri compose up -d --build
```

همین! بیلد چند دقیقه طول می‌کشد (اولین بار) و بعد:

- 🌐 سایت: **http://localhost:3000**
- 🐟 دامنهٔ محلی kiri: **http://app.learn-english.kiri.local** (با HTTPS خودکار kiri)
- 🩺 سلامت: **http://localhost:3000/api/uptime/health**

> دستور معادل با docker CLI (اگر راحت‌ترید): `docker --context kiri compose up -d --build`

### راه ۲ — اسکریپت آمادهٔ خود پروژه

```bash
sh scripts/kiri/start.sh     # بیلد + اجرا + راهنما چاپ می‌شود
sh scripts/kiri/stop.sh      # توقف
sh scripts/kiri/share.sh      # لینک عمومی رایگان
```
یا با npm:
```bash
npm run kiri:up
npm run kiri:down
npm run kiri:share
```
(روی ویندوز، این اسکریپت‌ها را داخل Git Bash / WSL اجرا کنید.)

### راه ۳ — دستی (build و run)

```bash
kiri build -t learn-english:1.0.3.0 .
kiri run -d --name learn-english -p 3000:3000 --env-file .env learn-english:1.0.3.0
```

---

## ۳) اشتراک‌گذاری عمومی (رایگان)

هر وقت خواستید سایتِ لوکالتان را روی اینترنت بگذارید (نمایش به دوستان/کارفرما، تست روی موبایل و…):

```bash
kiri share 3000
```

kiri یک URL عمومی می‌سازد و روی صفحه چاپ می‌کند — بدون تنظیم دامنه، بدون nginx، بدون هزینه. با `Ctrl+C` لینک قطع می‌شود.

---

## ۴) چه چیزی داخل کانتینر اجرا می‌شود؟

```
┌────────────── کانتینر learn-english (node:22-slim) ──────────────┐
│  Next.js standalone server (server.js) — پورت 3000               │
│  Healthcheck: هر ۳۰ ثانیه → /api/uptime/health                   │
│  متغیرهای محیطی از .env (compose خودش تزریق می‌کند)               │
└──────────────────────────────────────────────────────────────────┘
        │                    │                     │
        ▼                    ▼                     ▼
   دیتابیس TiDB Cloud     ردیس ابری          باکت B2 / DeepSeek / …
   (DATABASE_URL)         (REDIS_URL)      (همه از .env خوانده می‌شوند)
```

- دیتابیس و ردیسِ این پروژه روی ابرند؛ پس compose فقط یک سرویس `app` دارد — ساده و سبک.
- اگر روزی خواستید همه‌چیز آفلاین شود، در `docker-compose.yml` دو سرویس کامنت‌شدهٔ `db` (MariaDB) و `redis` آماده است؛ فقط از کامنت خارجشان کنید و `DATABASE_URL`/`REDIS_URL` را در `.env` به آن‌ها تغییر دهید.

### مهاجرت دیتابیس / Seed داخل کانتینر (اختیاری)

```bash
kiri exec learn-english npx prisma migrate deploy   # مهاجرت‌ها
kiri exec learn-english npx prisma db seed          # دادهٔ اولیه (دوره‌ها، بازی‌ها و …)
```

---

## ۵) دستورات روزمرهٔ kiri ( جایگزین‌های Docker )

| کار | با kiri | معادل docker |
|---|---|---|
| بالا آوردن | `kiri compose up -d --build` | `docker --context kiri compose up -d --build` |
| وضعیت | `kiri ps` | `docker --context kiri ps` |
| لاگ زنده | `kiri logs -f learn-english` | `docker --context kiri logs -f learn-english` |
| ورود به کانتینر | `kiri exec -it learn-english sh` | `docker --context kiri exec -it learn-english sh` |
| دوبیلد | `kiri compose up -d --build` | — |
| توقف | `kiri compose down` | `docker --context kiri compose down` |
| لینک عمومی | `kiri share 3000` | ✖ (ندارد) |
| دامنهٔ محلی | `http://app.learn-english.kiri.local` | ✖ (ندارد) |

> kiri به هر کانتینر دامنهٔ `name.kiri.local` و به هر سرویس compose دامنهٔ `service.project.kiri.local` می‌دهد — با HTTPS از CA خودِ kiri (مرورگرتان بعد از یک بار اعتماد به CA دیگر هشدار نمی‌دهد).

---

## ۶) بررسی سلامت سینتکس import/export (لوپ ۳ باره)

این نسخه ابزار مخصوص خودش را دارد:

```bash
sh scripts/kiri/check-loop.sh     # یا: npm run check:syntax
```

لوپ، بررسی سینتکس را **۳ بار** تکرار می‌کند؛ هر دور باید ✅ PASS شود. خودِ بررسی (`bun scripts/kiri/syntax-check.ts`):

1. تک‌تک فایل‌های `.ts/.tsx/.js/.mjs` پروژه پارس می‌شوند → خطای سینتکس (از جمله import/export خراب) کچ می‌شود.
2. مسیر همهٔ importهای داخلی (`@/…`, `./…`, `../…`) رزولو و با فایل روی دیسک تطبیق داده می‌شود → «import گم‌شده» هم پیدا می‌شود.

---

## ۷) اجرای لوکالِ بدون کانتینر (همیشه سالم است)

اگر خواستید بدون کانتینر اجرا کنید:

```bash
npm install
npx prisma generate
npm run dev          # http://localhost:3000
```

---

## ۸) رفع اشکال

| مشکل | راه‌حل |
|---|---|
| `kiri: command not found` | kiri نصب نیست → [runkiri.com/releases](https://runkiri.com/releases/) — بعد `kiri setup` |
| ویندوز: `sh` نیست | اسکریپت‌ها را در Git Bash یا WSL اجرا کنید، یا فقط: `kiri compose up -d --build` |
| بیلد در پرچم (فیلتر) شبکه گیر کرد | `kiri compose build --pull` حذف کش‌ها؛ پراکسی Docker خود را در تنظیمات kiri بگذارید |
| خطای دیتابیس بعد از اجرا | `kiri logs learn-english` را ببینید؛ سلامت DB: `http://localhost:3000/api/uptime/health` |
| پورت ۳۰۰۰ اشغال است | در `docker-compose.yml` پورت را عوض کنید (مثلاً `3001:3000`) و بعد `kiri share 3001` |
| لاگین/OAuth با لینک عمومی `kiri share` مشکل دارد | `NEXTAUTH_URL` باید با آدرسی که مرورگر باز می‌کند یکی باشد — در `docker-compose.yml` مقدارش را به همان URL عمومی تغییر دهید و `kiri compose up -d` را دوباره بزنید |
| ایمیج‌های قدیمی Docker لازم است | `kiri import` از Docker Desktop/OrbStack می‌آورد |

---

*English-1.0.3.0 · بازسازی برای kiri · ساخت: دورهٔ پروژه Learn-English*
